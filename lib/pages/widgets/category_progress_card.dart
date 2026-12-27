import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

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
            if (rows.isNotEmpty) SizedBox(height: Responsive.spacing(context)),
            ...rows.map((row) {
              final content = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        row.category,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      Row(
                        children: [
                          Text(
                            NumberFormat.currency(
                              symbol: 'Rs. ',
                              locale: 'en_PK',
                              decimalDigits: 0,
                            ).format(row.amount),
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: row.color,
                                ),
                          ),
                          if (row.onEdit != null) ...[
                            SizedBox(width: Responsive.smallSpacing(context)),
                            InkWell(
                              onTap: row.onEdit,
                              child: Icon(
                                Icons.edit,
                                size: 16,
                                color: AppTheme.accentColor,
                              ),
                            ),
                          ],
                          if (row.onTap != null) ...[
                            SizedBox(width: Responsive.smallSpacing(context)),
                            Icon(
                              Icons.chevron_right,
                              size: 16,
                              color: AppTheme.textColor.withValues(alpha: 0.4),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: Responsive.smallSpacing(context) / 2),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: row.ratio.clamp(0, 1),
                      backgroundColor: row.color.withValues(alpha: 0.2),
                      valueColor: AlwaysStoppedAnimation(row.color),
                      minHeight: 6,
                    ),
                  ),
                ],
              );

              return Padding(
                padding: EdgeInsets.only(bottom: Responsive.spacing(context)),
                child: row.onTap == null
                    ? content
                    : InkWell(onTap: row.onTap, child: content),
              );
            }),
          ],
        ),
      ),
    );
  }
}
