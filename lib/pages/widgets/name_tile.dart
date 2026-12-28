import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../utils/spend_stats.dart';
import '../../utils/theme.dart';

final money =
    NumberFormat.currency(symbol: 'Rs. ', locale: 'en_PK', decimalDigits: 0);

String times(int count) => count == 1 ? '1 time' : '$count times';

class NameTile extends StatelessWidget {
  const NameTile(
      {super.key,
      required this.name,
      required this.stats,
      required this.onTap});

  final String name;
  final SpendStats stats;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      onTap: onTap,
      title: Text(name,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyLarge),
      subtitle: Text('${times(stats.count)}  ·  usually '
          '${money.format(stats.usual)}'),
      trailing: Text(money.format(stats.total),
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(color: AppTheme.textColor)),
    );
  }
}
