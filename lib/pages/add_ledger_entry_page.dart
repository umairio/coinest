import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';
import '../providers/wallet_provider.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';
import 'widgets/wallet_selector.dart';

enum _LedgerDirection { gave, gotBack, borrowed, paidBack }

extension on _LedgerDirection {
  String get label {
    switch (this) {
      case _LedgerDirection.gave:
        return 'Gave';
      case _LedgerDirection.gotBack:
        return 'Got Back';
      case _LedgerDirection.borrowed:
        return 'Borrowed';
      case _LedgerDirection.paidBack:
        return 'Paid Back';
    }
  }

  String get category {
    switch (this) {
      case _LedgerDirection.gave:
        return 'Debt Given';
      case _LedgerDirection.gotBack:
        return 'Debt back';
      case _LedgerDirection.borrowed:
        return 'Debt taken';
      case _LedgerDirection.paidBack:
        return 'Debt Paid';
    }
  }

  TransactionType get type {
    switch (this) {
      case _LedgerDirection.gave:
      case _LedgerDirection.paidBack:
        return TransactionType.expense;
      case _LedgerDirection.gotBack:
      case _LedgerDirection.borrowed:
        return TransactionType.income;
    }
  }
}

/// Dedicated "udhaar book" style entry form: pick a contact, pick a
/// direction (Gave / Got Back / Borrowed / Paid Back), amount, date, note.
/// Submits as a normal transaction (via [FinanceProvider.addTransaction])
/// tagged with the contact so it shows up in both the Ledger tab and the
/// regular history/reports/wallet totals.
class AddLedgerEntryPage extends StatefulWidget {
  final String? initialContact;

  const AddLedgerEntryPage({super.key, this.initialContact});

  @override
  State<AddLedgerEntryPage> createState() => _AddLedgerEntryPageState();
}

class _AddLedgerEntryPageState extends State<AddLedgerEntryPage> {
  final _formKey = GlobalKey<FormState>();
  final _contactController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  _LedgerDirection _direction = _LedgerDirection.gave;
  DateTime _selectedDate = DateTime.now();
  bool _countsAsCash = true;
  String? _selectedWalletId;

  @override
  void initState() {
    super.initState();
    if (widget.initialContact != null) {
      _contactController.text = widget.initialContact!;
    }
  }

  @override
  void dispose() {
    _contactController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppTheme.accentColor,
                  surface: AppTheme.secondaryColor,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = Provider.of<FinanceProvider>(context, listen: false);
    final amount = double.parse(_amountController.text);

    await provider.addTransaction(
      type: _direction.type,
      category: _direction.category,
      amount: amount,
      date: _selectedDate,
      description: _noteController.text,
      contact: _contactController.text.trim(),
      countsAsCash: _countsAsCash,
    );
    await _applyWalletAdjustment(amount);

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _applyWalletAdjustment(double amount) async {
    if (_selectedWalletId == null || !_countsAsCash) return;

    final walletProvider = Provider.of<WalletProvider>(context, listen: false);
    for (final wallet in walletProvider.wallets) {
      if (wallet.id != _selectedWalletId) continue;

      final delta =
          _direction.type == TransactionType.income ? amount : -amount;
      await walletProvider.updateBalance(wallet.id, wallet.balance + delta);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<FinanceProvider>(context, listen: false);
    final wallets = context.watch<WalletProvider>().wallets;
    final pad = Responsive.padding(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Add Ledger Entry')),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'What happened?',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SizedBox(height: Responsive.spacing(context)),
              Wrap(
                spacing: Responsive.smallSpacing(context),
                runSpacing: Responsive.smallSpacing(context),
                children: _LedgerDirection.values.map((d) {
                  final selected = d == _direction;
                  return ChoiceChip(
                    label: Text(d.label),
                    selected: selected,
                    onSelected: (_) => setState(() => _direction = d),
                    selectedColor: AppTheme.accentColor.withValues(alpha: 0.3),
                  );
                }).toList(),
              ),
              SizedBox(height: Responsive.spacing2(context)),
              Autocomplete<String>(
                initialValue: TextEditingValue(text: _contactController.text),
                optionsBuilder: (textEditingValue) {
                  if (textEditingValue.text.isEmpty) {
                    return provider.ledgerContacts;
                  }
                  return provider.ledgerContacts.where((c) => c
                      .toLowerCase()
                      .contains(textEditingValue.text.toLowerCase()));
                },
                onSelected: (selection) => _contactController.text = selection,
                fieldViewBuilder: (context, controller, focusNode, onSubmit) {
                  controller.text = _contactController.text;
                  return TextFormField(
                    controller: controller,
                    focusNode: focusNode,
                    decoration: const InputDecoration(
                      labelText: 'Contact',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) => _contactController.text = value,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a contact name';
                      }
                      return null;
                    },
                  );
                },
              ),
              SizedBox(height: Responsive.spacing(context)),
              TextFormField(
                controller: _amountController,
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixText: 'Rs. ',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an amount';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              SizedBox(height: Responsive.spacing(context)),
              InkWell(
                onTap: () => _selectDate(context),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date',
                    border: OutlineInputBorder(),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                          '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}'),
                      const Icon(Icons.calendar_today,
                          color: AppTheme.accentColor),
                    ],
                  ),
                ),
              ),
              SizedBox(height: Responsive.spacing(context)),
              TextFormField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: Responsive.spacing(context)),
              CheckboxListTile(
                value: _countsAsCash,
                onChanged: (value) => setState(() {
                  _countsAsCash = value ?? true;
                  if (!_countsAsCash) _selectedWalletId = null;
                }),
                title: const Text('Counts as real cash'),
                subtitle: const Text(
                  'Turn off if this was settled without money actually moving '
                  '(e.g. an uneven bill split) - it still tracks in the ledger, '
                  'but won\'t affect Cash in Hand, History or Reports.',
                ),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                activeColor: AppTheme.accentColor,
              ),
              if (_countsAsCash) ...[
                SizedBox(height: Responsive.spacing(context)),
                Text(
                  'Wallet (optional)',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textColor.withValues(alpha: 0.8),
                      ),
                ),
                SizedBox(height: Responsive.smallSpacing(context)),
                WalletSelector(
                  wallets: wallets,
                  selectedWalletId: _selectedWalletId,
                  onChanged: (walletId) => setState(
                    () => _selectedWalletId = walletId,
                  ),
                ),
              ],
              SizedBox(height: Responsive.spacing2(context)),
              SizedBox(
                height: Responsive.buttonHeight(context),
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentColor,
                    foregroundColor: AppTheme.primaryColor,
                  ),
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
