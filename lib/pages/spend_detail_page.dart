import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/period_summary.dart';
import '../models/transaction_record.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';
import '../utils/responsive.dart';
import '../utils/spend_stats.dart';
import '../utils/theme.dart';
import 'transactions_list_screen.dart';
import 'widgets/day_views.dart';
import 'widgets/month_bar_chart.dart';
import 'widgets/month_grid.dart';
import 'widgets/name_tile.dart';

/// Everything about one category, one name, or every name containing a word.
class SpendDetailPage extends StatefulWidget {
  const SpendDetailPage.category(this.title, this.type,
      {super.key, this.range, this.periodLabel})
      : category = title,
        name = null,
        search = null;

  /// One description, which can also be renamed from here.
  const SpendDetailPage.name(String this.name, this.type,
      {super.key, this.range, this.periodLabel})
      : title = name,
        category = null,
        search = null;

  const SpendDetailPage.search(String this.search, this.type,
      {super.key, this.range, this.periodLabel})
      : title = 'All "$search"',
        category = null,
        name = null;

  final String title;
  final TransactionType type;
  final String? category;
  final String? name;
  final String? search;

  /// The period picked in Reports, or null for all of history.
  final DateTimeRange? range;
  final String? periodLabel;

  @override
  State<SpendDetailPage> createState() => _SpendDetailPageState();
}

class _SpendDetailPageState extends State<SpendDetailPage> {
  static const _shownNames = 10;

  /// The name shown, which changes when it is renamed.
  late String? _name = widget.name;
  DateTime? _month;
  DateTime? _day;
  bool _wholeHistory = false;
  bool _allNames = false;

  bool _matches(TransactionRecord t) {
    if (t.type != widget.type) return false;
    if (widget.category != null) return t.category == widget.category;
    if (_name != null) return nameKey(t.description) == nameKey(_name!);
    return nameKey(t.description).contains(nameKey(widget.search!));
  }

  void _open(String label, List<TransactionRecord> list) =>
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) =>
            TransactionsListScreen(periodLabel: label, transactions: list),
      ));

  Future<void> _rename(SpendStats stats) async {
    final controller = TextEditingController(text: _name);
    final to = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename or merge'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                  labelText: 'New name',
                  helperMaxLines: 3,
                  helperText: 'Changes ${times(stats.count)}. Use an existing '
                      'name to merge the two.'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, controller.text.trim()),
              child: const Text('Rename')),
        ],
      ),
    );
    if (!mounted || to == null || to.isEmpty || to == _name) return;

    final finance = context.read<FinanceProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final before = {for (final t in stats.transactions) t.id: t.description};
    final from = _name;
    await finance.renameDescriptions({for (final id in before.keys) id: to});
    if (!mounted) return;
    setState(() => _name = to);
    messenger.showSnackBar(SnackBar(
      content: Text('Renamed ${times(before.length)}'),
      behavior: SnackBarBehavior.floating,
      persist: false,
      duration: const Duration(seconds: 5),
      action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            await finance.renameDescriptions(before);
            if (mounted) setState(() => _name = from);
          }),
    ));
  }

  List<Widget> _days(BuildContext context, DateTimeRange range,
      SpendStats stats, String title) {
    final days = stats.days;
    // The latest day with anything in it, until another is picked.
    final day = _day ??
        (stats.count == 0
            ? null
            : DateUtils.dateOnly(stats.transactions.first.date));
    void pick(DateTime d) => setState(() => _day = d);
    final onDay = days[day] ?? SpendStats(const []);

    return [
      DayBars(
        range: range,
        days: days,
        color: widget.type == TransactionType.expense
            ? AppTheme.errorColor
            : AppTheme.incomeColor,
        selected: day,
        onSelected: pick,
      ),
      DayGrid(range: range, days: days, selected: day, onSelected: pick),
      if (day != null)
        Card(
          child: ListTile(
            title: Text(DateFormat('EEEE, d MMMM').format(day)),
            subtitle: Text('${times(onDay.count)}  ·  '
                '${money.format(onDay.total)}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: onDay.count == 0
                ? null
                : () => _open('$title - ${DateFormat('d MMM').format(day)}',
                    onDay.transactions),
          ),
        ),
    ];
  }

  Widget _figure(BuildContext context, String value, String label) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: Theme.of(context).textTheme.titleMedium),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );

  Widget _heading(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      );

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final range = _wholeHistory ? null : widget.range;
    // Renaming reaches every period, not only the one on screen.
    final everything = SpendStats(finance.allTransactions.where(_matches));
    final stats = range == null
        ? everything
        : SpendStats(everything.transactions.where((t) =>
            !t.date.isBefore(range.start) && !t.date.isAfter(range.end)));
    // A week or a month is shown day by day, anything longer by month.
    final byDay = range != null && range.duration.inDays <= 31;
    final title = _name ?? widget.title;
    final expense = widget.type == TransactionType.expense;
    final date = DateFormat('d MMM yyyy');
    // The newest month with anything in it, until another is picked.
    final month = _month ??
        (stats.count == 0
            ? DateTime(DateTime.now().year, DateTime.now().month)
            : DateTime(stats.transactions.first.date.year,
                stats.transactions.first.date.month));
    final inMonth = stats.months[month] ?? SpendStats(const []);
    final names = _name == null ? stats.names() : const <NameGroup>[];
    void pick(DateTime m) => setState(() => _month = m);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: AppTheme.accentColor,
        foregroundColor: AppTheme.primaryColor,
        actions: [
          if (_name != null && everything.count > 0)
            IconButton(
              onPressed: () => _rename(everything),
              icon: const Icon(Icons.drive_file_rename_outline),
              tooltip: 'Rename or merge',
            ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.all(Responsive.padding(context)),
        children: [
          if (widget.range != null) ...[
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(widget.periodLabel!)),
                const ButtonSegment(value: true, label: Text('All time')),
              ],
              selected: {_wholeHistory},
              showSelectedIcon: false,
              onSelectionChanged: (picked) =>
                  setState(() => _wholeHistory = picked.first),
            ),
            SizedBox(height: Responsive.spacing(context)),
          ],
          Card(
            child: Padding(
              padding: EdgeInsets.all(Responsive.padding(context)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(expense ? 'Spent' : 'Received'),
                  Text(money.format(stats.total),
                      style: Theme.of(context).textTheme.headlineMedium),
                  if (stats.count > 0) ...[
                    Text('${times(stats.count)}, '
                        '${date.format(stats.transactions.last.date)} to '
                        '${date.format(stats.transactions.first.date)}'),
                    const SizedBox(height: 14),
                    Row(children: [
                      _figure(context, money.format(stats.usual), 'Usually'),
                      _figure(
                          context, money.format(stats.smallest), 'Smallest'),
                      _figure(context, money.format(stats.biggest), 'Biggest'),
                    ]),
                    const SizedBox(height: 10),
                    // 1 January 2024 was a Monday.
                    Text('Most often on '
                        '${DateFormat('EEEE').format(DateTime(2024, 1, stats.commonWeekday!))}s'),
                  ],
                ],
              ),
            ),
          ),
          if (byDay) ...[
            _heading(context, 'Every day'),
            ..._days(context, range, stats, title),
          ] else if (stats.count > 0) ...[
            _heading(context, 'Every month'),
            MonthBarChart(
              history: [
                for (final entry in stats.months.entries)
                  PeriodSummary(
                    label: '',
                    range: DateTimeRange(start: entry.key, end: entry.key),
                    income: expense ? 0 : entry.value.total,
                    expenses: expense ? entry.value.total : 0,
                    expenseCategoryTotals: const {},
                    incomeCategoryTotals: const {},
                    transactions: entry.value.transactions,
                  ),
              ],
              showIncome: !expense,
              showExpenses: expense,
              selected: month,
              onSelected: pick,
              today: range != null && range.end.isBefore(DateTime.now())
                  ? range.end
                  : null,
            ),
            MonthGrid(months: stats.months, selected: month, onSelected: pick),
            Card(
              child: ListTile(
                title: Text(DateFormat('MMMM yyyy').format(month)),
                subtitle: Text('${times(inMonth.count)}  ·  '
                    '${money.format(inMonth.total)}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: inMonth.count == 0
                    ? null
                    : () => _open(
                        '$title - ${DateFormat('MMM yyyy').format(month)}',
                        inMonth.transactions),
              ),
            ),
          ],
          if (names.isNotEmpty) ...[
            _heading(context, 'By name'),
            Card(
              child: Column(children: [
                for (final group in _allNames ? names : names.take(_shownNames))
                  NameTile(
                    name: group.name,
                    stats: group.stats,
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => SpendDetailPage.name(
                        group.name,
                        widget.type,
                        range: range,
                        periodLabel: widget.periodLabel,
                      ),
                    )),
                  ),
                if (!_allNames && names.length > _shownNames)
                  TextButton(
                    onPressed: () => setState(() => _allNames = true),
                    child: Text('Show all ${names.length}'),
                  ),
              ]),
            ),
          ],
          if (stats.count > 0) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => _open(title, stats.transactions),
              child: Text('See all ${stats.count} payments'),
            ),
          ],
        ],
      ),
    );
  }
}
