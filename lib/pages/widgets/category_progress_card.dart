import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

/// Told apart on the dark themes; repeats after the last one.
const _shares = [
  Color(0xFF4DD0B1),
  Color(0xFF64B5F6),
  Color(0xFFFFB74D),
  Color(0xFFBA68C8),
  Color(0xFFFF8A80),
  Color(0xFFDCE775),
  Color(0xFF4DD0E1),
  Color(0xFFF06292),
  Color(0xFFA1887F),
  Color(0xFF90A4AE),
];

class CategoryProgressRow {
  final String category;
  final double amount;
  final double ratio;
  final Color color;
  final VoidCallback? onEdit;

  /// When set, the row is tappable (e.g. to drill into that category's
  /// transactions for the period).
  final VoidCallback? onTap;

  const CategoryProgressRow({
    required this.category,
    required this.amount,
    required this.ratio,
    required this.color,
    this.onEdit,
    this.onTap,
  });
}

class CategoryProgressCard extends StatelessWidget {
  final String title;
  final List<CategoryProgressRow> rows;
  final String emptyMessage;

  /// Optional total row (e.g. "Total Income") shown above the category
  /// breakdown, so a section's total and its per-category split can live
  /// in one card instead of two.
  final String? totalLabel;
  final double? totalAmount;
  final Color? totalColor;

  const CategoryProgressCard({
    super.key,
    required this.title,
    required this.rows,
    required this.emptyMessage,
    this.totalLabel,
    this.totalAmount,
    this.totalColor,
  });

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty && totalLabel == null) {
      return Center(
        child: Text(
          emptyMessage,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      );
    }

    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            if (totalLabel != null) ...[
              SizedBox(height: Responsive.smallSpacing(context)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(totalLabel!,
                      style: Theme.of(context).textTheme.bodyLarge),
                  Text(
                    NumberFormat.currency(
                      symbol: 'Rs. ',
                      locale: 'en_PK',
                      decimalDigits: 0,
                    ).format(totalAmount ?? 0),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: totalColor,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
              const Divider(),
            ],
            if (rows.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(
                    vertical: Responsive.smallSpacing(context)),
                child: Text(emptyMessage,
                    style: Theme.of(context).textTheme.bodyMedium),
              ),
            if (rows.isNotEmpty) ..._split(context),
          ],
        ),
      ),
    );
  }

  /// One bar shared by all the categories, largest first, then a line each.
  List<Widget> _split(BuildContext context) {
    final sorted = [...rows]..sort((a, b) => b.amount.compareTo(a.amount));
    final money = NumberFormat.currency(
        symbol: 'Rs. ', locale: 'en_PK', decimalDigits: 0);
    final text = Theme.of(context).textTheme;
    Color colorAt(int i) => _shares[i % _shares.length];

    return [
      SizedBox(height: Responsive.spacing(context)),
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: 14,
          child: Row(
            children: [
              for (final (i, row) in sorted.indexed)
                if (row.ratio > 0)
                  Expanded(
                    // Never so thin that a category disappears.
                    flex: (row.ratio * 1000).round().clamp(8, 1000),
                    child: Container(
                      margin: const EdgeInsets.only(right: 1),
                      color: colorAt(i),
                    ),
                  ),
            ],
          ),
        ),
      ),
      SizedBox(height: Responsive.smallSpacing(context)),
      for (final (i, row) in sorted.indexed)
        InkWell(
          onTap: row.onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration:
                      BoxDecoration(color: colorAt(i), shape: BoxShape.circle),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(row.category,
                      overflow: TextOverflow.ellipsis, style: text.bodyMedium),
                ),
                Text(
                  row.ratio > 0 && row.ratio < 0.01
                      ? '<1%'
                      : '${(row.ratio * 100).round()}%',
                  style: text.bodySmall,
                ),
                const SizedBox(width: 12),
                Text(money.format(row.amount),
                    style: text.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold, color: row.color)),
                if (row.onEdit != null) ...[
                  SizedBox(width: Responsive.smallSpacing(context)),
                  InkWell(
                    onTap: row.onEdit,
                    child:
                        Icon(Icons.edit, size: 16, color: AppTheme.accentColor),
                  ),
                ],
                if (row.onTap != null) ...[
                  SizedBox(width: Responsive.smallSpacing(context)),
                  Icon(Icons.chevron_right,
                      size: 16,
                      color: AppTheme.textColor.withValues(alpha: 0.4)),
                ],
              ],
            ),
          ),
        ),
    ];
  }
}
