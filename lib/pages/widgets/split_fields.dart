import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/wallet.dart';
import '../../utils/theme.dart';

/// Picks the wallets a transaction is split across and how much each takes.
/// [parts] belongs to the caller; the null key is Cash in Hand. The form is
/// only valid when the parts add up to [total].
class SplitFields extends StatelessWidget {
  const SplitFields(
      {super.key,
      required this.wallets,
      required this.parts,
      required this.total,
      required this.onChanged});

  final List<Wallet> wallets;
  final Map<String?, TextEditingController> parts;
  final double total;
  final VoidCallback onChanged;

  static double _value(TextEditingController c) =>
      double.tryParse(c.text.trim()) ?? 0;

  double get _remaining =>
      total - parts.values.fold(0.0, (sum, c) => sum + _value(c));

  String? _problem() {
    if (parts.length < 2) return 'Pick at least two wallets';
    if (parts.values.any((c) => _value(c) <= 0)) {
      return 'Enter an amount for each wallet';
    }
    if (_remaining.abs() >= 0.005) return 'The parts must add up to the amount';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final names = {null: 'CIH', for (final w in wallets) w.id: w.name};
    final remaining = _remaining;

    return FormField<void>(
      validator: (_) => _problem(),
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final MapEntry(key: id, value: name) in names.entries)
                FilterChip(
                  key: ValueKey('split-chip-$name'),
                  label: Text(name),
                  selected: parts.containsKey(id),
                  onSelected: (on) {
                    if (on) {
                      parts[id] = TextEditingController();
                    } else {
                      final removed = parts.remove(id);
                      // Its field is still on screen until the next frame.
                      WidgetsBinding.instance
                          .addPostFrameCallback((_) => removed?.dispose());
                    }
                    onChanged();
                  },
                ),
            ],
          ),
          for (final MapEntry(key: id, value: controller) in parts.entries)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextField(
                key: ValueKey('split-amount-${names[id]}'),
                controller: controller,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration:
                    InputDecoration(labelText: names[id], prefixText: 'Rs. '),
                onChanged: (_) => onChanged(),
              ),
            ),
          const SizedBox(height: 8),
          // Once Save has been refused, say what is still wrong, and drop the
          // message as soon as it is put right.
          Builder(builder: (context) {
            final problem = field.hasError ? _problem() : null;
            return Text(
              problem ??
                  'Remaining: ${remaining.toStringAsFixed(remaining == remaining.roundToDouble() ? 0 : 2)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: problem == null ? null : AppTheme.errorColor),
            );
          }),
        ],
      ),
    );
  }
}
