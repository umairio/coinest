import 'package:flutter/material.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

/// Card to display when there is no data.
class EmptyStateCard extends StatelessWidget {
  final String message;
  const EmptyStateCard({super.key, required this.message});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.account_balance_wallet,
                size: Responsive.iconSize(context) * 2,
                color: AppTheme.accentColor,
              ),
              SizedBox(height: Responsive.spacing(context)),
              Text(
                message,
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
