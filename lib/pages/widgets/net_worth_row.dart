import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

/// Shows all-time net worth (all income ever recorded minus all expenses
/// ever recorded), masked by default behind an eye icon so it isn't visible
/// at a glance — tap the eye to reveal or hide it.
class NetWorthRow extends StatefulWidget {
  final double amount;
  const NetWorthRow({super.key, required this.amount});

  @override
  State<NetWorthRow> createState() => _NetWorthRowState();
}

class _NetWorthRowState extends State<NetWorthRow> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    final isNegative = widget.amount < 0;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Net Worth', style: Theme.of(context).textTheme.titleMedium),
            SizedBox(height: Responsive.smallSpacing(context)),
            Text(
              _revealed
                  ? NumberFormat.currency(
                      symbol: 'Rs. ',
                      locale: 'en_PK',
                      decimalDigits: 0,
                    ).format(widget.amount)
                  : 'Rs. ••••••',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: _revealed && isNegative
                        ? AppTheme.errorColor
                        : AppTheme.accentColor,
                  ),
            ),
          ],
        ),
        IconButton(
          icon: Icon(
            _revealed ? Icons.visibility : Icons.visibility_off,
            color: AppTheme.textColor,
          ),
          onPressed: () => setState(() => _revealed = !_revealed),
        ),
      ],
    );
  }
}
