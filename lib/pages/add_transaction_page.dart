import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/transaction_record.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';
import '../utils/categories.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';

/// Returned via Navigator.pop when [AddTransactionPage] is used in edit mode,
/// so the caller (e.g. TransactionsListScreen) can update its own local list
/// without re-fetching from the provider.
class TransactionEditResult {
  final String transactionId;
  /// Null means the transaction was deleted.
  final TransactionRecord? updated;
  TransactionEditResult({required this.transactionId, this.updated});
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

  late TransactionType _selectedType;
  late String _selectedCategory;
  late DateTime _selectedDate;

  bool get _isEditing => widget.existingTransaction != null;

  List<String> _expenseCategories = List.of(Categories.expense);
  List<String> _incomeCategories = List.of(Categories.income);

  List<String> get _categories =>
      _selectedType == TransactionType.expense ? _expenseCategories : _incomeCategories;

  String get _customCategoriesKey => _selectedType == TransactionType.expense
      ? Categories.customExpenseCategoriesKey
      : Categories.customIncomeCategoriesKey;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTransaction;
    _selectedType = existing?.type ?? TransactionType.expense;
    _selectedCategory = existing?.category ?? Categories.expense.first;
    _selectedDate = existing?.date ?? DateTime.now();
    if (existing != null) {
      _amountController.text = existing.amount.toString();
      _descriptionController.text = existing.description;
    }
    _loadCustomCategories();
  }

  Future<void> _loadCustomCategories() async {
    final prefs = await SharedPreferences.getInstance();
    final customExpense = prefs.getStringList(Categories.customExpenseCategoriesKey) ?? [];
    final customIncome = prefs.getStringList(Categories.customIncomeCategoriesKey) ?? [];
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
    if (!customCategories.contains(category) && !_categories.contains(category)) {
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
            border: OutlineInputBorder(),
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

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = Provider.of<FinanceProvider>(context, listen: false);
    final amount = double.parse(_amountController.text);
    final description = _descriptionController.text;

    if (_isEditing) {
      final updated = widget.existingTransaction!.copyWith(
        type: _selectedType,
        category: _selectedCategory,
        amount: amount,
        date: _selectedDate,
        description: description,
      );
      await provider.updateTransaction(updated);
      if (!mounted) return;
      Navigator.of(context).pop(
        TransactionEditResult(transactionId: updated.id, updated: updated),
      );
      return;
    }

    provider.addTransaction(
      type: _selectedType,
      category: _selectedCategory,
      amount: amount,
      date: _selectedDate,
      description: description,
    );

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
    setState(() {
      _selectedDate = DateTime.now();
      _selectedCategory = _categories[0];
    });
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: const Text('Are you sure you want to delete this transaction? This cannot be undone.'),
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
    if (confirmed != true || !mounted) return;

    final provider = Provider.of<FinanceProvider>(context, listen: false);
    final id = widget.existingTransaction!.id;
    await provider.deleteTransaction(id);
    if (!mounted) return;
    Navigator.of(context).pop(TransactionEditResult(transactionId: id, updated: null));
  }

  @override
  Widget build(BuildContext context) {
    final form = SingleChildScrollView(
      padding: EdgeInsets.all(Responsive.padding(context)),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: EdgeInsets.all(Responsive.padding(context)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isEditing ? 'Edit Transaction' : 'Add Transaction',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    SizedBox(height: Responsive.spacing(context)),
                    SegmentedButton<TransactionType>(
                      segments: const [
                        ButtonSegment(
                          value: TransactionType.expense,
                          label: Text('Expense'),
                          icon: Icon(Icons.arrow_upward),
                        ),
                        ButtonSegment(
                          value: TransactionType.income,
                          label: Text('Income'),
                          icon: Icon(Icons.arrow_downward),
                        ),
                      ],
                      selected: {_selectedType},
                      onSelectionChanged: (selection) {
                        setState(() {
                          _selectedType = selection.first;
                          _selectedCategory = _categories.first;
                        });
                      },
                    ),
                    SizedBox(height: Responsive.spacing(context)),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _selectedCategory,
                            decoration: InputDecoration(
                              labelText: 'Category',
                              labelStyle:
                                  const TextStyle(color: AppTheme.textColor),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            dropdownColor: AppTheme.secondaryColor,
                            items: _categories.map((String category) {
                              return DropdownMenuItem<String>(
                                value: category,
                                child: Text(
                                  category,
                                  style: const TextStyle(
                                      color: AppTheme.textColor),
                                ),
                              );
                            }).toList(),
                            onChanged: (String? newValue) {
                              setState(() {
                                _selectedCategory = newValue!;
                              });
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
                      ],
                    ),
                    SizedBox(height: Responsive.spacing(context)),
                    TextFormField(
                      controller: _amountController,
                      decoration: InputDecoration(
                        labelText: 'Amount',
                        labelStyle: const TextStyle(color: AppTheme.textColor),
                        prefixText: 'Rs. ',
                        prefixStyle: const TextStyle(color: AppTheme.textColor),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                              color: AppTheme.textColor.withValues(alpha: 0.5)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppTheme.accentColor),
                        ),
                      ),
                      style: const TextStyle(color: AppTheme.textColor),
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
                        labelText: 'Description',
                        labelStyle: const TextStyle(color: AppTheme.textColor),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                              color: AppTheme.textColor.withValues(alpha: 0.5)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppTheme.accentColor),
                        ),
                      ),
                      style: const TextStyle(color: AppTheme.textColor),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter a description';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: Responsive.spacing(context)),
                    InkWell(
                      onTap: () => _selectDate(context),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Date',
                          labelStyle:
                              const TextStyle(color: AppTheme.textColor),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                              style: const TextStyle(color: AppTheme.textColor),
                            ),
                            const Icon(
                              Icons.calendar_today,
                              color: AppTheme.accentColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: Responsive.spacing(context) * 1.5),
                    SizedBox(
                      height: Responsive.buttonHeight(context),
                      child: ElevatedButton(
                        onPressed: _submitForm,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.accentColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          _isEditing ? 'Save Changes' : 'Add ${_selectedType.label}',
                          style: TextStyle(
                            fontSize: Responsive.body(context),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (!_isEditing) return form;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Transaction'),
        actions: [
          IconButton(
            onPressed: _confirmDelete,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete',
          ),
        ],
      ),
      body: form,
    );
  }
}
