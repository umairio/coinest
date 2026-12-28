import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../utils/theme.dart';

/// One period in the tile's graph.
class FlowBar {
  const FlowBar(
      {required this.start,
      required this.label,
      required this.income,
      required this.expenses,
      this.picked = false});

  final DateTime start;
  final String label;
  final double income;
  final double expenses;
  final bool picked;
}

/// The period and its arrows, what was saved, money in and out, and bars
/// comparing it with the periods around it.
class FlowTile extends StatelessWidget {
  const FlowTile(
      {super.key,
      required this.title,
      required this.income,
      required this.expenses,
      required this.bars,
      required this.onPick,
      required this.savedHidden,
      required this.onToggleSaved,
      this.onPrevious,
      this.onNext});

  final String title;
  final double income;
  final double expenses;
  final List<FlowBar> bars;
  final ValueChanged<DateTime> onPick;
  final bool savedHidden;
  final VoidCallback onToggleSaved;

  /// Null for periods that cannot be stepped through.
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  static final _money =
      NumberFormat.currency(symbol: 'Rs. ', locale: 'en_PK', decimalDigits: 0);

  Widget _key(BuildContext context, Color color, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 7),
          Text(text, style: Theme.of(context).textTheme.bodySmall),
        ],
      );

  @override
  Widget build(BuildContext context) {
    const height = 120.0;
    final text = Theme.of(context).textTheme;
    final saved = income - expenses;
    final highest =
        bars.fold(1.0, (h, b) => math.max(h, math.max(b.income, b.expenses)));

    Widget bar(double value, Color color, bool picked) => Container(
          width: 10,
          height: value <= 0 ? 2 : math.max(2, height * value / highest),
          decoration: BoxDecoration(
            color: color.withValues(alpha: picked ? 1 : 0.6),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (onPrevious != null)
                  IconButton(
                      onPressed: onPrevious,
                      tooltip: 'Previous',
                      icon: const Icon(Icons.chevron_left)),
                Expanded(
                  child: Text(title,
                      textAlign: TextAlign.center, style: text.titleMedium),
                ),
                if (onNext != null)
                  IconButton(
                      onPressed: onNext,
                      tooltip: 'Next',
                      icon: const Icon(Icons.chevron_right)),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Flexible(
                  child: Text(
                    savedHidden
                        ? '***** saved'
                        : saved >= 0
                            ? '${_money.format(saved)} saved'
                            : '${_money.format(-saved)} more out than in',
                    style: text.headlineSmall?.copyWith(
                        color: !savedHidden && saved < 0
                            ? AppTheme.errorColor
                            : null),
                  ),
                ),
                IconButton(
                  onPressed: onToggleSaved,
                  tooltip: savedHidden ? 'Show savings' : 'Hide savings',
                  icon: Icon(
                      savedHidden ? Icons.visibility : Icons.visibility_off,
                      size: 18),
                ),
              ],
            ),
            Wrap(spacing: 18, children: [
              _key(
                  context, AppTheme.incomeColor, 'In ${_money.format(income)}'),
              _key(context, AppTheme.errorColor,
                  'Out ${_money.format(expenses)}'),
            ]),
            if (bars.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final b in bars)
                    Expanded(
                      child: Semantics(
                        label: '${b.label}: in ${_money.format(b.income)}, '
                            'out ${_money.format(b.expenses)}',
                        button: true,
                        selected: b.picked,
                        child: InkWell(
                          key: ValueKey('flow-${b.start.toIso8601String()}'),
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => onPick(b.start),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: b.picked
                                  ? AppTheme.textColor.withValues(alpha: 0.08)
                                  : null,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              children: [
                                SizedBox(
                                  height: height,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      bar(b.income, AppTheme.incomeColor,
                                          b.picked),
                                      const SizedBox(width: 2),
                                      bar(b.expenses, AppTheme.errorColor,
                                          b.picked),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(b.label,
                                    maxLines: 1,
                                    softWrap: false,
                                    style:
                                        text.bodySmall?.copyWith(fontSize: 11)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
