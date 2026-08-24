import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import '../models/expense.dart';
import '../models/monthly_data.dart';
import '../services/database_helper.dart';

class ExpenseProvider with ChangeNotifier {
  final SharedPreferences _prefs;
  final List<Expense> _expenses = [];
  double _monthlyIncome = 0;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  DateTime selectedMonth = DateTime.now();

  ExpenseProvider(this._prefs) {
    _loadData();
  }

  List<Expense> get expenses => _getCurrentMonthExpenses();
  double get monthlyIncome => _monthlyIncome;
  double get totalExpenses =>
      expenses.fold(0, (sum, expense) => sum + expense.amount);
  double get remainingBudget => _monthlyIncome - totalExpenses;

  Map<String, double> get categoryTotals {
    final Map<String, double> totals = {};
    for (var expense in expenses) {
      totals[expense.category] =
          (totals[expense.category] ?? 0) + expense.amount;
    }
    return totals;
  }

  void _loadData() {
    // Load monthly income
    _monthlyIncome = _prefs.getDouble('monthly_income') ?? 0;

    // Load expenses from SharedPreferences
    final expensesJson = _prefs.getStringList('expenses') ?? [];
    _expenses.clear();
    _expenses.addAll(
      expensesJson
          .map((jsonStr) => Expense.fromJson(json.decode(jsonStr)))
          .toList(),
    );
    notifyListeners();
  }

  void _saveData() {
    // Save monthly income
    _prefs.setDouble('monthly_income', _monthlyIncome);

    // Save expenses
    final expensesJson = _expenses.map((e) => json.encode(e.toJson())).toList();
    _prefs.setStringList('expenses', expensesJson);
  }

  void setMonthlyIncome(double income) {
    _monthlyIncome = income;
    _saveData();
    notifyListeners();
  }

  void addExpense({
    required String category,
    required double amount,
    required DateTime date,
    required String description,
  }) {
    final expense = Expense(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      category: category,
      amount: amount,
      date: date,
      description: description,
    );

    _expenses.add(expense);
    _saveData();
    notifyListeners();
  }

  void deleteExpense(String id) {
    _expenses.removeWhere((expense) => expense.id == id);
    _saveData();
    notifyListeners();
  }

  void clearAllData() {
    _expenses.clear();
    _monthlyIncome = 0;
    _saveData();
    notifyListeners();
  }

  Future<void> loadExpenses() async {
    _expenses.clear();
    _expenses.addAll(await _dbHelper.getExpensesByMonth(selectedMonth));
    notifyListeners();
  }

  Future<void> updateExpense(Expense expense) async {
    await _dbHelper.updateExpense(expense);
    await loadExpenses();
  }

  void setSelectedMonth(DateTime month) {
    selectedMonth = month;
    loadExpenses();
  }

  List<MonthlyData> getMonthlyHistory() {
    if (_expenses.isEmpty) return [];

    // Group expenses by month
    final Map<String, List<Expense>> monthlyExpenses = {};
    for (var expense in _expenses) {
      final monthKey = DateFormat('yyyy-MM').format(expense.date);
      monthlyExpenses.putIfAbsent(monthKey, () => []).add(expense);
    }

    // Convert to MonthlyData objects
    final List<MonthlyData> history = [];
    monthlyExpenses.forEach((monthKey, expenses) {
      final date = DateFormat('yyyy-MM').parse(monthKey);
      final totalExpenses = expenses.fold(0.0, (sum, e) => sum + e.amount);

      // Calculate category totals for this month
      final Map<String, double> categoryTotals = {};
      for (var expense in expenses) {
        categoryTotals[expense.category] =
            (categoryTotals[expense.category] ?? 0) + expense.amount;
      }

      history.add(MonthlyData(
        date: date,
        income: _monthlyIncome, // Using current monthly income for all months
        expenses: totalExpenses,
        remaining: _monthlyIncome - totalExpenses,
        categoryTotals: categoryTotals,
      ));
    });

    // Sort by date, most recent first
    history.sort((a, b) => b.date.compareTo(a.date));
    return history;
  }

  // Get expenses for current month only
  List<Expense> _getCurrentMonthExpenses() {
    final now = DateTime.now();
    return _expenses.where((expense) {
      return expense.date.year == now.year && expense.date.month == now.month;
    }).toList();
  }

  // Get all expenses (used for history view)
  List<Expense> get allExpenses => _expenses;

  // Get expenses for a specific month
  List<Expense> getExpensesForMonth(DateTime month) {
    return _expenses.where((expense) {
      return expense.date.year == month.year &&
          expense.date.month == month.month;
    }).toList();
  }
}
