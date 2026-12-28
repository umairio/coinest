import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/transaction_record.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';
import '../providers/wallet_provider.dart';
import '../services/database_helper.dart';
import '../utils/categories.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';
import '../utils/undo.dart';
import 'widgets/description_suggestions.dart';
import 'widgets/split_fields.dart';
import 'widgets/wallet_selector.dart';

/// Returned via Navigator.pop when [AddTransactionPage] is used in edit mode,
/// so the caller (e.g. TransactionsListScreen) can update its own local list
/// without re-fetching from the provider.
class TransactionEditResult {
  final String transactionId;

  /// Null means the transaction was deleted.
  final TransactionRecord? updated;

  /// The extra transactions made by splitting this one.
  final List<String> addedIds;
  TransactionEditResult(
      {required this.transactionId, this.updated, this.addedIds = const []});
}

class AddTransactionPage extends StatefulWidget {
  /// When non-null, the page edits this transaction instead of adding a new
  /// one - it's pushed as its own route (with an AppBar/back button/delete
  /// action) and pops with a [TransactionEditResult] on save or delete.
  final TransactionRecord? existingTransaction;

  const AddTransactionPage({super.key, this.existingTransaction});

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  final _contactController = TextEditingController();

  late TransactionType _selectedType;
  String? _selectedCategory;
  String? _selectedWalletId;

  /// Paying from (or into) several wallets: each chosen one has its own
  /// amount. The null key is Cash in Hand.
  bool _split = false;
  final Map<String?, TextEditingController> _parts = {};

  bool get _splitting => _split && (!_isDebtCategory || _countsAsCash);

  /// Turning split on while editing starts from what is already saved: its
  /// wallet, holding the whole amount.
  void _setSplit(bool on) => setState(() {
        _split = on;
        if (on && _isEditing && _parts.isEmpty) {
          _parts[_selectedWalletId] =
              TextEditingController(text: _amountController.text);
        }
      });
  late DateTime _selectedDate;
  bool _countsAsCash = true;

  /// Guards against a double-tap on Save/Delete firing the async save or
  /// delete twice (which would create a duplicate transaction, or double
  /// up the wallet balance adjustment).
  bool _isSaving = false;

  bool get _isEditing => widget.existingTransaction != null;

  bool get _isDebtCategory =>
      _selectedCategory != null &&
      FinanceProvider.debtCategories.contains(_selectedCategory);

  List<String> _expenseCategories = List.of(Categories.expense);
  List<String> _incomeCategories = List.of(Categories.income);

  List<String> get _categories => _selectedType == TransactionType.expense
      ? _expenseCategories
      : _incomeCategories;

  String get _customCategoriesKey => _selectedType == TransactionType.expense
      ? Categories.customExpenseCategoriesKey
      : Categories.customIncomeCategoriesKey;

  List<String> get _builtInCategories =>
      _selectedType == TransactionType.expense
          ? Categories.expense
          : Categories.income;

  bool get _canRemoveSelectedCategory {
    final category = _selectedCategory;
    return !_isEditing &&
        category != null &&
        !_builtInCategories.contains(category);
  }

  @override
  void initState() {
    super.initState();
    // A leftover "Undo" message would cover the Save button.
    if (widget.existingTransaction != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ScaffoldMessenger.of(context).removeCurrentSnackBar();
      });
    }
    final existing = widget.existingTransaction;
    _selectedType = existing?.type ?? TransactionType.expense;
    _selectedCategory = existing?.category;
    _selectedDate = existing?.date ?? DateTime.now();
    if (existing != null) {
      _amountController.text = existing.amount.toString();
      _descriptionController.text = existing.description;
      _contactController.text = existing.contact ?? '';
      _countsAsCash = existing.countsAsCash;
      _selectedWalletId = existing.walletId;
    }
    _loadCustomCategories();
  }

  Future<void> _loadCustomCategories() async {
    final prefs = await SharedPreferences.getInstance();
    final customExpense =
        prefs.getStringList(Categories.customExpenseCategoriesKey) ?? [];
    final customIncome =
        prefs.getStringList(Categories.customIncomeCategoriesKey) ?? [];
    setState(() {
      _expenseCategories = [...Categories.expense, ...customExpense];
      _incomeCategories = [...Categories.income, ...customIncome];
      // If we're editing a transaction whose category isn't in the known
      // lists (e.g. it was a custom one saved under a different key), keep
      // it selectable rather than silently falling back to the first item.
      final existingCategory = widget.existingTransaction?.category;
      if (existingCategory != null && !_categories.contains(existingCategory)) {
        if (_selectedType == TransactionType.expense) {
          _expenseCategories = [..._expenseCategories, existingCategory];
        } else {
          _incomeCategories = [..._incomeCategories, existingCategory];
        }
      }
    });
  }

  Future<void> _saveCustomCategory(String category) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _customCategoriesKey;
    final customCategories = prefs.getStringList(key) ?? [];
    if (!customCategories.contains(category) &&
        !_categories.contains(category)) {
      customCategories.add(category);
      await prefs.setStringList(key, customCategories);
      setState(() {
        if (_selectedType == TransactionType.expense) {
          _expenseCategories.add(category);
        } else {
          _incomeCategories.add(category);
        }
        _selectedCategory = category;
      });
    } else {
      setState(() => _selectedCategory = category);
    }
  }

  Future<void> _removeSelectedCustomCategory() async {
    final category = _selectedCategory;
    if (category == null || !_canRemoveSelectedCategory) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Category'),
        content: Text('Remove "$category" from your custom categories?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: AppTheme.primaryColor,
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final prefs = await SharedPreferences.getInstance();
    final customCategories = prefs.getStringList(_customCategoriesKey) ?? [];
    customCategories.remove(category);
    await prefs.setStringList(_customCategoriesKey, customCategories);

    if (!mounted) return;
    setState(() {
      if (_selectedType == TransactionType.expense) {
        _expenseCategories.remove(category);
      } else {
        _incomeCategories.remove(category);
      }
      _selectedCategory = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$category removed')),
    );
  }

  Future<void> _showAddCategoryDialog() async {
    final TextEditingController categoryController = TextEditingController();
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add New Category'),
        content: TextField(
          controller: categoryController,
          decoration: const InputDecoration(
            labelText: 'Category Name',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (categoryController.text.isNotEmpty) {
                _saveCustomCategory(categoryController.text.trim());
                Navigator.pop(context);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    _contactController.dispose();
    _clearParts();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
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
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _clearParts() {
    for (final controller in _parts.values) {
      controller.dispose();
    }
    _parts.clear();
  }

  Future<void> _submitForm() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final provider = Provider.of<FinanceProvider>(context, listen: false);
    final amount = double.parse(_amountController.text);
    final description = _descriptionController.text;
    final contact = _isDebtCategory && _contactController.text.trim().isNotEmpty
        ? _contactController.text.trim()
        : null;
    // Only debt categories carry meaning for this flag; anything else is
    // always a real cash movement.
    final countsAsCash = _isDebtCategory ? _countsAsCash : true;

    // A split is saved as one ordinary transaction per wallet.
    final parts = _splitting
        ? {
            for (final part in _parts.entries)
              part.key: double.parse(part.value.text.trim()),
          }
        : {_selectedWalletId: amount};
    var shares = parts.entries.toList();

    Future<void> moveWallet(String? walletId, double share) async {
      if (walletId == null || !countsAsCash) return;
      await _bumpWallet(
          walletId, _selectedType == TransactionType.income ? share : -share);
    }

    TransactionRecord? updated;
    if (_isEditing) {
      // The first part stays as the edited transaction.
      final first = shares.first;
      shares = shares.sublist(1);
      // Built directly (not via copyWith) so a non-debt category explicitly
      // clears any stale contact rather than copyWith's null-coalescing
      // silently preserving the old value.
      updated = TransactionRecord(
        id: widget.existingTransaction!.id,
        type: _selectedType,
        category: _selectedCategory!,
        amount: first.value,
        date: _selectedDate,
        description: description,
        contact: contact,
        countsAsCash: countsAsCash,
        walletId: first.key,
      );
      await provider.updateTransaction(updated);
      await _reverseWalletEffect(widget.existingTransaction!);
      await moveWallet(first.key, first.value);
    }

    final addedIds = <String>[];
    for (final MapEntry(key: walletId, value: share) in shares) {
      await provider.addTransaction(
        type: _selectedType,
        category: _selectedCategory!,
        amount: share,
        date: _selectedDate,
        description: description,
        contact: contact,
        countsAsCash: countsAsCash,
        walletId: walletId,
      );
      addedIds.add(provider.editLog.first.subject.id);
      await moveWallet(walletId, share);
    }

    if (updated != null) {
      if (!mounted) return;
      showUndoSnackBar(ScaffoldMessenger.of(context), provider,
          context.read<WalletProvider>(),
          changes: 1 + addedIds.length);
      Navigator.of(context).pop(TransactionEditResult(
          transactionId: updated.id, updated: updated, addedIds: addedIds));
      return;
    }

    if (!mounted) return;
    FocusScope.of(context).unfocus();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${_selectedType.label} added successfully'),
        backgroundColor: AppTheme.accentColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );

    _descriptionController.clear();
    _amountController.clear();
    _contactController.clear();
    setState(() {
      _selectedDate = DateTime.now();
      _selectedCategory = null;
      _selectedWalletId = null;
      _split = false;
      _clearParts();
      _isSaving = false;
    });
  }

  Future<void> _bumpWallet(String walletId, double delta) async {
    final walletProvider = Provider.of<WalletProvider>(context, listen: false);
    for (final wallet in walletProvider.wallets) {
      if (wallet.id != walletId) continue;
      await walletProvider.updateBalance(wallet.id, wallet.balance + delta);
      return;
    }
  }

  /// Takes back what [saved] did to its wallet, before it is changed or
  /// removed.
  Future<void> _reverseWalletEffect(TransactionRecord saved) async {
    if (saved.walletId == null || !saved.countsAsCash) return;
    await _bumpWallet(
        saved.walletId!, saved.isIncome ? -saved.amount : saved.amount);
  }

  Future<void> _showTransactionDetails() async {
    final opened = widget.existingTransaction;
    if (opened == null) return;

    try {
      // Read storage directly so the details can reveal a stale screen as
      // well as distinguish separate transactions that otherwise look alike.
      final saved = await DatabaseHelper.instance.getTransactionById(opened.id);
      if (!mounted) return;
      String contactLabel(TransactionRecord transaction) {
        final contact = transaction.contact?.trim();
        return contact == null || contact.isEmpty ? 'Not set' : contact;
      }

      String dateLabel(TransactionRecord transaction) =>
          DateFormat('d MMM yyyy').format(transaction.date);
      final details = [
        'Transaction ID: ${opened.id}',
        'Category: ${opened.category}',
        'Amount: ${opened.formattedAmount}',
        if (opened.description.isNotEmpty) 'Description: ${opened.description}',
        '',
        'Date when opened: ${dateLabel(opened)}',
        'Contact when opened: ${contactLabel(opened)}',
        '',
        if (saved == null)
          'This transaction is no longer in the database.'
        else ...[
          'Saved date: ${dateLabel(saved)}',
          'Saved contact: ${contactLabel(saved)}',
          'Counts as real cash: ${saved.countsAsCash ? 'Yes' : 'No'}',
          if (!DateUtils.isSameDay(opened.date, saved.date)) ...[
            '',
            'The saved date differs from the date shown when this entry was opened.',
          ],
        ],
      ].join('\n');

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Transaction details'),
          content: SingleChildScrollView(child: SelectableText(details)),
          actions: [
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: details));
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(content: Text('Transaction details copied')),
                );
              },
              icon: const Icon(Icons.copy_outlined),
              label: const Text('Copy details'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not load transaction details')),
      );
    }
  }

  Future<void> _confirmDelete() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: const Text(
            'Are you sure you want to delete this transaction? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      if (mounted) setState(() => _isSaving = false);
      return;
    }
    if (!mounted) return;

    final provider = Provider.of<FinanceProvider>(context, listen: false);
    final existing = widget.existingTransaction!;
    final id = existing.id;
    await _reverseWalletEffect(existing);
    await provider.deleteTransaction(id);
    if (!mounted) return;
    showUndoSnackBar(ScaffoldMessenger.of(context), provider,
        context.read<WalletProvider>());
    Navigator.of(context)
        .pop(TransactionEditResult(transactionId: id, updated: null));
  }

  void _selectType(TransactionType type) {
    if (type == _selectedType) return;
    setState(() {
      _selectedType = type;
      _selectedCategory = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Keep controls within reach on tall phones, while preserving room
    // for fields on shorter screens and in landscape.
    final screenSize = MediaQuery.sizeOf(context);
    final topPadding = screenSize.width > screenSize.height
        ? 16.0
        : (24.0 + (screenSize.height - 700.0) * 0.16).clamp(16.0, 72.0);
    final pad = Responsive.padding(context);
    final wallets = context.watch<WalletProvider>().wallets;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);

    final body = Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(pad, topPadding, pad, pad),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _isEditing
                        ? 'Transaction type'
                        : 'What would you like to add?',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  SizedBox(height: Responsive.spacing(context)),
                  Row(
                    children: [
                      Expanded(
                        child: _TypeChoiceButton(
                          label: 'Expense',
                          icon: Icons.arrow_upward,
                          color: AppTheme.errorColor,
                          selected: _selectedType == TransactionType.expense,
                          onTap: () => _selectType(TransactionType.expense),
                        ),
                      ),
                      SizedBox(width: Responsive.smallSpacing(context)),
                      Expanded(
                        child: _TypeChoiceButton(
                          label: 'Income',
                          icon: Icons.arrow_downward,
                          color: AppTheme.accentColor,
                          selected: _selectedType == TransactionType.income,
                          onTap: () => _selectType(TransactionType.income),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: Responsive.spacing2(context)),
                  InkWell(
                    onTap: () => _selectDate(context),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Date',
                        labelStyle: TextStyle(color: AppTheme.textColor),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            DateFormat('EEE, d MMM yyyy').format(_selectedDate),
                            style: TextStyle(color: AppTheme.textColor),
                          ),
                          Icon(
                            Icons.calendar_today,
                            color: AppTheme.accentColor,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Today'),
                        selected: DateUtils.isSameDay(_selectedDate, today),
                        onSelected: (_) =>
                            setState(() => _selectedDate = today),
                      ),
                      ChoiceChip(
                        label: const Text('Yesterday'),
                        selected: DateUtils.isSameDay(_selectedDate, yesterday),
                        onSelected: (_) =>
                            setState(() => _selectedDate = yesterday),
                      ),
                    ],
                  ),
                  SizedBox(height: Responsive.spacing(context)),
                  TextFormField(
                    controller: _amountController,
                    onChanged: (_) {
                      if (_split) setState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: 'Amount',
                      labelStyle: TextStyle(color: AppTheme.textColor),
                      prefixText: 'Rs. ',
                      prefixStyle: TextStyle(color: AppTheme.textColor),
                    ),
                    style: TextStyle(color: AppTheme.textColor),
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
                  TextFormField(
                    controller: _descriptionController,
                    decoration: InputDecoration(
                      labelText: 'Description (optional)',
                      labelStyle: TextStyle(color: AppTheme.textColor),
                    ),
                    style: TextStyle(color: AppTheme.textColor),
                  ),
                  DescriptionSuggestions(
                    controller: _descriptionController,
                    transactions:
                        context.watch<FinanceProvider>().allTransactions,
                  ),
                  SizedBox(height: Responsive.spacing(context)),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedCategory,
                          hint: Text(
                            'Select category',
                            style: TextStyle(color: AppTheme.textColor),
                          ),
                          decoration: InputDecoration(
                            labelText: 'Category',
                            labelStyle: TextStyle(color: AppTheme.textColor),
                          ),
                          dropdownColor: AppTheme.secondaryColor,
                          items: _categories.map((String category) {
                            return DropdownMenuItem<String>(
                              value: category,
                              child: Text(
                                category,
                                style: TextStyle(color: AppTheme.textColor),
                              ),
                            );
                          }).toList(),
                          onChanged: (String? newValue) {
                            setState(() {
                              _selectedCategory = newValue;
                            });
                          },
                          validator: (value) {
                            if (value == null) {
                              return 'Please select a category';
                            }
                            return null;
                          },
                        ),
                      ),
                      SizedBox(width: Responsive.smallSpacing(context)),
                      IconButton(
                        onPressed: _showAddCategoryDialog,
                        icon: const Icon(Icons.add_circle_outline),
                        color: AppTheme.accentColor,
                        tooltip: 'Add New Category',
                      ),
                      if (_canRemoveSelectedCategory)
                        IconButton(
                          onPressed: _removeSelectedCustomCategory,
                          icon: const Icon(Icons.delete_outline),
                          color: AppTheme.errorColor,
                          tooltip: 'Remove Custom Category',
                        ),
                    ],
                  ),
                  if (!_isDebtCategory || _countsAsCash) ...[
                    SizedBox(height: Responsive.spacing(context)),
                    Text(
                      'Wallet (optional)',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textColor.withValues(alpha: 0.8),
                          ),
                    ),
                    SizedBox(height: Responsive.smallSpacing(context)),
                    SwitchListTile(
                      value: _split,
                      onChanged: _setSplit,
                      title: const Text('Split across wallets'),
                      contentPadding: EdgeInsets.zero,
                    ),
                    if (_splitting)
                      SplitFields(
                        wallets: context.watch<WalletProvider>().wallets,
                        parts: _parts,
                        total: double.tryParse(_amountController.text) ?? 0,
                        onChanged: () => setState(() {}),
                      )
                    else
                      WalletSelector(
                        wallets: wallets,
                        selectedWalletId: _selectedWalletId,
                        onChanged: (walletId) => setState(
                          () => _selectedWalletId = walletId,
                        ),
                      ),
                  ],
                  if (_isDebtCategory) ...[
                    SizedBox(height: Responsive.spacing(context)),
                    Autocomplete<String>(
                      initialValue:
                          TextEditingValue(text: _contactController.text),
                      optionsBuilder: (textEditingValue) {
                        final provider = Provider.of<FinanceProvider>(context,
                            listen: false);
                        if (textEditingValue.text.isEmpty) {
                          return provider.ledgerContacts;
                        }
                        return provider.ledgerContacts.where((c) => c
                            .toLowerCase()
                            .contains(textEditingValue.text.toLowerCase()));
                      },
                      onSelected: (selection) =>
                          _contactController.text = selection,
                      fieldViewBuilder:
                          (context, controller, focusNode, onSubmit) {
                        controller.text = _contactController.text;
                        return TextFormField(
                          controller: controller,
                          focusNode: focusNode,
                          decoration: InputDecoration(
                            labelText: 'Contact',
                            labelStyle: TextStyle(color: AppTheme.textColor),
                          ),
                          style: TextStyle(color: AppTheme.textColor),
                          onChanged: (value) => _contactController.text = value,
                          validator: (value) {
                            if (_isDebtCategory &&
                                (value == null || value.trim().isEmpty)) {
                              return 'Please enter a contact name';
                            }
                            return null;
                          },
                        );
                      },
                    ),
                    CheckboxListTile(
                      value: _countsAsCash,
                      onChanged: (value) => setState(() {
                        _countsAsCash = value ?? true;
                        if (!_countsAsCash) _selectedWalletId = null;
                      }),
                      title: Text(
                        'Counts as real cash',
                        style: TextStyle(color: AppTheme.textColor),
                      ),
                      subtitle: const Text(
                        'Off if settled without money moving (e.g. an uneven bill '
                        'split) - stays in the Ledger, but won\'t affect Cash in Hand, '
                        'History or Reports.',
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      activeColor: AppTheme.accentColor,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        _buildSubmitBar(context),
      ],
    );

    if (!_isEditing) return body;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Transaction'),
        actions: [
          IconButton(
            onPressed: _isSaving ? null : _showTransactionDetails,
            icon: const Icon(Icons.info_outline),
            tooltip: 'Transaction details',
          ),
          IconButton(
            onPressed: _isSaving ? null : _confirmDelete,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete',
          ),
        ],
      ),
      body: body,
    );
  }

  /// Fixed to the bottom of the screen (not the end of the scroll content)
  /// so the primary action is always within thumb reach.
  Widget _buildSubmitBar(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        Responsive.padding(context),
        Responsive.smallSpacing(context),
        Responsive.padding(context),
        Responsive.smallSpacing(context) +
            MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: AppTheme.secondaryColor,
        boxShadow: const [
          BoxShadow(
              color: Colors.black26, blurRadius: 8, offset: Offset(0, -2)),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: Responsive.buttonHeight(context),
        child: ElevatedButton(
          onPressed: _isSaving ? null : _submitForm,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.accentColor,
            foregroundColor: AppTheme.primaryColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _isSaving
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text('Saving…'),
                  ],
                )
              : Text(
                  _isEditing ? 'Save Changes' : 'Add ${_selectedType.label}',
                  style: TextStyle(
                    fontSize: Responsive.body(context),
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      ),
    );
  }
}

class _TypeChoiceButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _TypeChoiceButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(32),
      child: Container(
        height: Responsive.buttonHeight(context) * 1.2,
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.2)
              : AppTheme.textColor.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(32),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: selected ? color : AppTheme.textColor),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: selected ? color : AppTheme.textColor,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
