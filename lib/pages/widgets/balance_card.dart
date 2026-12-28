import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../providers/finance_provider.dart';
import '../../utils/theme.dart';

final _money =
    NumberFormat.currency(symbol: 'Rs. ', locale: 'en_PK', decimalDigits: 0);

final _plain =
    NumberFormat.decimalPatternDigits(locale: 'en_PK', decimalDigits: 0);

/// The headline of the home screen: what was saved this month, with the money
/// in and out underneath.
class BalanceCard extends StatelessWidget {
  const BalanceCard({super.key, required this.provider});

  final FinanceProvider provider;

  @override
  Widget build(BuildContext context) {
    final saved =
        provider.totalIncomeThisMonth - provider.totalExpensesThisMonth;
    final accent = AppTheme.accentColor;
    Widget circle(double size) => DecoratedBox(
          decoration: BoxDecoration(
              shape: BoxShape.circle, color: accent.withValues(alpha: 0.12)),
          child: SizedBox.square(dimension: size),
        );

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
                accent.withValues(alpha: 0.16), AppTheme.secondaryColor),
            AppTheme.secondaryColor,
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(top: -40, right: -20, child: circle(130)),
          Positioned(top: 40, right: -60, child: circle(130)),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  child: Text(
                    _money.format(saved),
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: saved < 0 ? AppTheme.errorColor : accent),
                  ),
                ),
                Text('Saved this month',
                    style: TextStyle(color: AppTheme.mutedTextColor)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _Flow(
                        label: 'Inflow',
                        amount:
                            '+${_plain.format(provider.totalIncomeThisMonth)}',
                        icon: Icons.trending_up_rounded,
                        color: AppTheme.incomeColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Flow(
                        label: 'Outflow',
                        amount:
                            '-${_plain.format(provider.totalExpensesThisMonth)}',
                        icon: Icons.trending_down_rounded,
                        color: AppTheme.errorColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Flow extends StatelessWidget {
  const _Flow(
      {required this.label,
      required this.amount,
      required this.icon,
      required this.color});

  final String label;
  final String amount;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.textColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: color,
            child: Icon(icon, size: 22, color: AppTheme.primaryColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 11, color: AppTheme.mutedTextColor)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(amount,
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textColor)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
