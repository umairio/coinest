import 'package:flutter/material.dart';

import '../../models/transaction_record.dart';
import '../../utils/spend_stats.dart';

/// Past descriptions matching what is typed, so the same thing gets the same
/// name.
class DescriptionSuggestions extends StatelessWidget {
  const DescriptionSuggestions(
      {super.key, required this.controller, required this.transactions});

  final TextEditingController controller;
  final List<TransactionRecord> transactions;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) {
        final names = suggestNames(transactions, value.text);
        if (names.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final name in names)
                ActionChip(
                  label: Text(name),
                  onPressed: () => controller.value = TextEditingValue(
                    text: name,
                    selection: TextSelection.collapsed(offset: name.length),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
