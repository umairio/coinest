import 'package:flutter/material.dart';

import '../../models/transaction_record.dart';
import '../../models/transaction_type.dart';
import '../../utils/spend_stats.dart';
import '../spend_detail_page.dart';
import 'name_tile.dart';

/// Spending grouped by description, for the period picked, with a search.
class NamesView extends StatefulWidget {
  const NamesView(
      {super.key, required this.transactions, this.range, this.periodLabel});

  final DateTimeRange? range;
  final String? periodLabel;

  final List<TransactionRecord> transactions;

  @override
  State<NamesView> createState() => _NamesViewState();
}

class _NamesViewState extends State<NamesView> {
  static const _shown = 50;

  String _search = '';
  bool _byTimes = false;

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    const type = TransactionType.expense;
    final wanted = nameKey(_search);
    final range = widget.range;
    final matches = SpendStats(widget.transactions.where((t) =>
        t.type == type &&
        nameKey(t.description).contains(wanted) &&
        (range == null ||
            !t.date.isBefore(range.start) && !t.date.isAfter(range.end))));
    final names = matches.names();
    if (_byTimes) {
      names.sort((a, b) => b.stats.count.compareTo(a.stats.count));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          onChanged: (value) => setState(() => _search = value),
          decoration: const InputDecoration(
              hintText: 'Search a place, person or thing',
              prefixIcon: Icon(Icons.search)),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            for (final (label, byTimes) in [
              ('Most money', false),
              ('Most times', true)
            ])
              ChoiceChip(
                label: Text(label),
                selected: _byTimes == byTimes,
                onSelected: (_) => setState(() => _byTimes = byTimes),
              ),
          ],
        ),
        const SizedBox(height: 10),
        // Every spelling and variation of what was searched, added up.
        if (wanted.isNotEmpty && matches.count > 0)
          Card(
            child: ListTile(
              title: Text('All "${_search.trim()}": ${times(matches.count)}'),
              subtitle: Text(money.format(matches.total)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _open(SpendDetailPage.search(_search.trim(), type,
                  range: range, periodLabel: widget.periodLabel)),
            ),
          ),
        Card(
          child: Column(children: [
            for (final group in names.take(_shown))
              NameTile(
                name: group.name,
                stats: group.stats,
                onTap: () => _open(SpendDetailPage.name(group.name, type,
                    range: range, periodLabel: widget.periodLabel)),
              ),
            if (names.isEmpty)
              const Padding(
                  padding: EdgeInsets.all(20), child: Text('Nothing found')),
            if (names.length > _shown)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text('${names.length - _shown} more. Search to find '
                    'them.'),
              ),
          ]),
        ),
      ],
    );
  }
}
