import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/ledger_contact_summary.dart';
import '../providers/finance_provider.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';
import 'add_ledger_entry_page.dart';
import 'contact_ledger_detail_page.dart';

/// "Udhaar book" style ledger: one row per contact with a running debt
/// balance (green = they owe the user, red = the user owes them), derived
/// from transactions tagged with a contact under the debt categories.
class LedgerPage extends StatefulWidget {
  const LedgerPage({super.key});

  @override
  State<LedgerPage> createState() => _LedgerPageState();
}

enum _LedgerSort {
  owesYou('Owes you'),
  youOwe('You owe'),
  name('Name');

  const _LedgerSort(this.label);
  final String label;
}

class _LedgerPageState extends State<LedgerPage> {
  _LedgerSort _sort = _LedgerSort.owesYou;

  /// By name, or by balance with the chosen side on top and largest first;
  /// settled people then go last.
  int _compare(LedgerContactSummary a, LedgerContactSummary b) {
    final byName = a.contact.toLowerCase().compareTo(b.contact.toLowerCase());
    if (_sort == _LedgerSort.name) return byName;
    final side = _sort == _LedgerSort.owesYou ? 1 : -1;
    int group(double balance) => balance == 0
        ? 2
        : balance * side > 0
            ? 0
            : 1;
    final x = a.netReceivable, y = b.netReceivable;
    final byGroup = group(x) - group(y);
    if (byGroup != 0) return byGroup;
    final bySize = y.abs().compareTo(x.abs());
    return bySize != 0 ? bySize : byName;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FinanceProvider>(
      builder: (context, provider, child) {
        final summaries = provider.ledgerSummaries..sort(_compare);

        double youWillGet = 0;
        double youWillGive = 0;
        for (final s in summaries) {
          if (s.netReceivable > 0) {
            youWillGet += s.netReceivable;
          } else if (s.netReceivable < 0) {
            youWillGive += -s.netReceivable;
          }
        }

        return Scaffold(
          body: Column(
            children: [
              Padding(
                padding: EdgeInsets.all(Responsive.padding(context)),
                child: Row(
                  children: [
                    Expanded(
                      child: _TotalTile(
                        label: 'You Will Get',
                        amount: youWillGet,
                        color: AppTheme.accentColor,
                        icon: Icons.arrow_downward,
                      ),
                    ),
                    SizedBox(width: Responsive.smallSpacing(context)),
                    Expanded(
                      child: _TotalTile(
                        label: 'You Will Give',
                        amount: youWillGive,
                        color: AppTheme.errorColor,
                        icon: Icons.arrow_upward,
                      ),
                    ),
                  ],
                ),
              ),
              if (summaries.length > 1)
                Padding(
                  padding: EdgeInsets.only(
                      left: Responsive.padding(context),
                      right: Responsive.padding(context),
                      bottom: Responsive.smallSpacing(context)),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (final sort in _LedgerSort.values)
                          ChoiceChip(
                            label: Text(sort.label),
                            selected: _sort == sort,
                            onSelected: (_) => setState(() => _sort = sort),
                          ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: summaries.isEmpty
                    ? _buildEmptyState(context)
                    : ListView.builder(
                        padding: EdgeInsets.symmetric(
                              horizontal: Responsive.padding(context),
                            ) +
                            EdgeInsets.only(
                                bottom: MediaQuery.paddingOf(context).bottom),
                        itemCount: summaries.length,
                        itemBuilder: (context, index) {
                          final summary = summaries[index];
                          final balance = summary.netReceivable;
                          final color = balance > 0
                              ? AppTheme.incomeColor
                              : (balance < 0
                                  ? AppTheme.errorColor
                                  : AppTheme.textColor);
                          final label = balance > 0
                              ? 'Owes you'
                              : (balance < 0 ? 'You owe' : 'Settled');

                          return Card(
                            margin: EdgeInsets.only(
                                bottom: Responsive.spacing(context)),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: color.withValues(alpha: 0.12),
                                child: Icon(
                                  balance > 0
                                      ? Icons.south_west_rounded
                                      : balance < 0
                                          ? Icons.north_east_rounded
                                          : Icons.check_rounded,
                                  color: color,
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                summary.contact,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                              subtitle:
                                  Text(label, style: TextStyle(color: color)),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    NumberFormat.currency(
                                      symbol: 'Rs. ',
                                      locale: 'en_PK',
                                      decimalDigits: 0,
                                    ).format(balance.abs()),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(
                                          color: color,
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(Icons.chevron_right_rounded,
                                      size: 20, color: AppTheme.mutedTextColor),
                                ],
                              ),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ContactLedgerDetailPage(
                                      contact: summary.contact),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
          // Lifted above the navigation bar, which the page scrolls behind.
          floatingActionButton: Padding(
            padding:
                EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
            child: FloatingActionButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AddLedgerEntryPage()),
              ),
              backgroundColor: AppTheme.accentColor,
              child: Icon(Icons.add, color: AppTheme.primaryColor),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long,
            size: Responsive.iconSize(context) * 2,
            color: AppTheme.accentColor,
          ),
          SizedBox(height: Responsive.spacing(context)),
          Text(
            'No ledger entries yet',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          SizedBox(height: Responsive.smallSpacing(context)),
          Text(
            'Tap + to record money given or borrowed',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}

class _TotalTile extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  final IconData icon;

  const _TotalTile({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(Responsive.padding(context)),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 4),
              Text(
                label,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: color),
              ),
            ],
          ),
          SizedBox(height: Responsive.smallSpacing(context) / 2),
          Text(
            NumberFormat.currency(
              symbol: 'Rs. ',
              locale: 'en_PK',
              decimalDigits: 0,
            ).format(amount),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }
}
