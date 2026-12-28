import 'package:flutter/material.dart';

import '../../utils/banks.dart';
import 'wallet_avatar.dart';

/// The wallet name field, offering banks that match what is typed.
class BankNameField extends StatelessWidget {
  const BankNameField(
      {super.key,
      required this.controller,
      required this.onPicked,
      required this.onTyped});

  final TextEditingController controller;
  final ValueChanged<Bank> onPicked;
  final VoidCallback onTyped;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Room for the floating label, which the dialog would otherwise clip.
        const SizedBox(height: 10),
        TextFormField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Wallet or bank name'),
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) => onTyped(),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Please enter a wallet name'
              : null,
        ),
        // Listed in place, as a dropdown would not fit inside the dialog.
        ValueListenableBuilder(
          valueListenable: controller,
          builder: (context, value, _) {
            final matches = suggestBanks(value.text);
            // Nothing to offer once the name is a bank's own.
            if (matches.any((b) => b.name == value.text)) {
              return const SizedBox.shrink();
            }
            return Column(
              children: [
                for (final bank in matches.take(4))
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: BankLogo(bank: bank, radius: 16),
                    title: Text(bank.name),
                    onTap: () {
                      controller.text = bank.name;
                      onPicked(bank);
                    },
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
