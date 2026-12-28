import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'dart:convert';
import '../models/transaction_record.dart';
import '../models/edit_log_entry.dart';
import '../models/transaction_type.dart';
import '../models/period_summary.dart';
import '../models/ledger_contact_summary.dart';
import '../models/monthly_trend_point.dart';
import '../services/database_helper.dart';

/// Single source of truth for all income/expense data. SQLite (via
/// [DatabaseHelper]) is the only persistence for transactions; SharedPreferences
/// is used only for the one-time migration of data from the old
/// SharedPreferences-backed expense list, plus custom-category lists and the
/// notification toggle (handled elsewhere).
class FinanceProvider with ChangeNotifier {
  static const _migratedPrefsFlagKey = 'migrated_prefs_expenses_v1';
  static const _legacyExpensesKey = 'expenses';

  final SharedPreferences _prefs;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  List<TransactionRecord> _all = [];
  bool _isLoading = true;

  FinanceProvider(this._prefs) {
    _init();
  }

  bool get isLoading => _isLoading;

  Future<void> _init() async {
    await _migrateLegacyPrefsExpenses();
    await _loadAll();
    await _loadPlannedAmounts();
    _loadEditLog();
    _isLoading = false;
    notifyListeners();
  }

  /// One-time migration: the previous provider wrote expenses to
  /// SharedPreferences (JSON, key 'expenses') in some code paths while others
  /// wrote to SQLite directly, so a real device could have expenses that only
  /// ever landed in SharedPreferences. Carry those forward into SQLite once.
  Future<void> _migrateLegacyPrefsExpenses() async {
    if (_prefs.getBool(_migratedPrefsFlagKey) == true) return;

    final legacyJson = _prefs.getStringList(_legacyExpensesKey) ?? [];
    if (legacyJson.isNotEmpty) {
      final existingIds =
          (await _dbHelper.getAllTransactions()).map((t) => t.id).toSet();
      final toInsert = <TransactionRecord>[];
      for (final jsonStr in legacyJson) {
        try {
          final map = json.decode(jsonStr) as Map<String, dynamic>;
          final id = map['id'] as String;
          if (existingIds.contains(id)) continue;
          toInsert.add(TransactionRecord(
            id: id,
            type: TransactionType.expense,
            category: map['category'] as String,
            amount: (map['amount'] as num).toDouble(),
            date: DateTime.parse(map['date'] as String),
            description: map['description'] as String? ?? '',
          ));
        } catch (_) {
          // Skip malformed legacy entries rather than fail the whole migration.
        }
      }
      if (toInsert.isNotEmpty) {
        await _dbHelper.insertTransactions(toInsert);
      }
    }

    await _prefs.setBool(_migratedPrefsFlagKey, true);
    await _prefs.remove(_legacyExpensesKey);
  }

  Future<void> _loadAll() async {
    _all = await _dbHelper.getAllTransactions();
    notifyListeners();
  }

  /// Re-reads everything after a backup restore.
  Future<void> reload() async {
    _loadEditLog();
    await _loadPlannedAmounts();
    await _loadAll();
  }

  // ---- CRUD ----

  Future<void> addTransaction({
    required TransactionType type,
    required String category,
    required double amount,
    required DateTime date,
    required String description,
    String? contact,
    bool countsAsCash = true,
    String? walletId,
  }) async {
    final tx = TransactionRecord(
      id: const Uuid().v4(),
      type: type,
      category: category,
      amount: amount,
      date: date,
      description: description,
      contact: contact,
      countsAsCash: countsAsCash,
      walletId: walletId,
    );
    await _dbHelper.insertTransaction(tx);
    await _record(after: tx);
    await _loadAll();
  }

  Future<void> updateTransaction(TransactionRecord transaction) async {
    final before = _byId(transaction.id);
    await _dbHelper.updateTransaction(transaction);
    await _record(before: before, after: transaction);
    await _loadAll();
  }

  /// Sets new descriptions by transaction id. Kept out of the edit log: one
  /// rename can touch hundreds of rows and would push everything else out.
  Future<void> renameDescriptions(Map<String, String> byId) async {
    for (final MapEntry(key: id, value: description) in byId.entries) {
      final current = _byId(id);
      if (current == null) continue;
      await _dbHelper
          .updateTransaction(current.copyWith(description: description));
    }
    await _loadAll();
  }

  Future<void> deleteTransaction(String id) async {
    final before = _byId(id);
    await _dbHelper.deleteTransaction(id);
    if (before != null) await _record(before: before);
    await _loadAll();
  }

  Future<void> clearAllData() async {
    await _dbHelper.deleteAllTransactions();
    await _clearEditLog();
    await _loadAll();
  }

  /// Bulk-imports transactions (e.g. from a CSV) in one batch. Returns the
  /// number of rows inserted.
  Future<int> bulkImportTransactions(
      List<TransactionRecord> transactions) async {
    final count = await _dbHelper.insertTransactions(transactions);
    await _loadAll();
    return count;
  }

  // ---- Edit log ----

  static const _editLogKey = 'edit_log';
  static const _editLogLimit = 100;
  List<EditLogEntry> _editLog = [];
  final Set<String> _undoing = {};

  /// Changes made by hand, newest first. Imports and restores are not in it.
  List<EditLogEntry> get editLog => List.unmodifiable(_editLog);

  TransactionRecord? _byId(String id) {
    for (final t in _all) {
      if (t.id == id) return t;
    }
    return null;
  }

  void _loadEditLog() {
    final raw = _prefs.getString(_editLogKey);
    _editLog = raw == null
        ? []
        : [
            for (final entry in jsonDecode(raw) as List)
              EditLogEntry.fromJson(Map<String, dynamic>.from(entry as Map)),
          ];
  }

  Future<void> _saveEditLog() => _prefs.setString(
      _editLogKey, jsonEncode([for (final e in _editLog) e.toJson()]));

  Future<void> _record(
      {TransactionRecord? before, TransactionRecord? after}) async {
    _editLog = [
      EditLogEntry(
          id: const Uuid().v4(),
          at: DateTime.now(),
          before: before,
          after: after),
      ..._editLog.take(_editLogLimit - 1),
    ];
    await _saveEditLog();
  }

  Future<void> _clearEditLog() async {
    _editLog = [];
    await _prefs.remove(_editLogKey);
  }

  /// Only while the transaction is still as the entry left it, so that undo
  /// never overwrites a later change.
  bool canUndo(EditLogEntry entry) {
    // The caller's copy may be old: the entry can have been undone or cleared
    // since, or be in the middle of being undone.
    final logged = _editLog.any((e) => e.id == entry.id && !e.undone);
    if (!logged || _undoing.contains(entry.id)) return false;
    final current = _byId(entry.subject.id);
    final after = entry.after;
    if (after == null) return current == null;
    return current != null && mapEquals(current.toMap(), after.toMap());
  }

  /// Reverses [entry] and returns how much each wallet balance must change.
  Future<Map<String, double>> undo(EditLogEntry entry) async {
    if (!canUndo(entry)) return {};
    _undoing.add(entry.id);
    final before = entry.before, after = entry.after;
    if (before == null) {
      await _dbHelper.deleteTransaction(after!.id);
    } else if (after == null) {
      await _dbHelper.insertTransaction(before);
    } else {
      await _dbHelper.updateTransaction(before);
    }

    final deltas = <String, double>{};
    void move(TransactionRecord? t, int sign) {
      final wallet = t?.walletId;
      if (t == null || wallet == null || !t.countsAsCash) return;
      final effect = t.isIncome ? t.amount : -t.amount;
      deltas[wallet] = (deltas[wallet] ?? 0) + sign * effect;
    }

    move(after, -1);
    move(before, 1);

    _editLog = [
      for (final e in _editLog) e.id == entry.id ? e.asUndone() : e,
    ];
    await _saveEditLog();
    await _loadAll();
    _undoing.remove(entry.id);
    return deltas;
  }

  // ---- Raw access ----

  /// Transactions that actually moved cash - excludes ledger entries marked
  /// `countsAsCash = false` (e.g. a debt settled by unevenly splitting a
  /// bill, never touching a wallet). This is the basis for every
  /// cash-affecting view: History, Reports, Dashboard, Net Worth. The
  /// Ledger tab intentionally reads [_all] directly instead, since debt
  /// standing is real whether or not cash moved for it.
  List<TransactionRecord> get _cash =>
      _all.where((t) => t.countsAsCash).toList();

  List<TransactionRecord> get allTransactions => List.unmodifiable(_cash);

  /// Backups include ledger-only entries as well as cash transactions.
  List<TransactionRecord> get transactionsForExport => List.unmodifiable(_all);

  /// All-time net (all income ever recorded minus all expenses ever recorded).
  /// This is the basis for the computed "Cash in Hand" wallet: total money
  /// minus whatever's sitting in the other named wallets.
  double get totalNetWorth =>
      _sum(_cash.where((t) => t.isIncome)) -
      _sum(_cash.where((t) => t.isExpense));

  List<TransactionRecord> forRange(DateTimeRange range) {
    return _cash
        .where(
            (t) => !t.date.isBefore(range.start) && !t.date.isAfter(range.end))
        .toList();
  }

  DateTimeRange monthRange(DateTime month) {
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 0, 23, 59, 59);
    return DateTimeRange(start: start, end: end);
  }

  /// The full span of recorded cash-affecting data, or today (zero-width)
  /// if there's none.
  DateTimeRange get allTimeRange {
    if (_cash.isEmpty) {
      final now = DateTime.now();
      return DateTimeRange(start: now, end: now);
    }
    final dates = _cash.map((t) => t.date);
    return DateTimeRange(
      start: dates.reduce((a, b) => a.isBefore(b) ? a : b),
      end: dates.reduce((a, b) => a.isAfter(b) ? a : b),
    );
  }

  // ---- Current-month convenience (Dashboard) ----

  List<TransactionRecord> get currentMonthTransactions =>
      forRange(monthRange(DateTime.now()));

  List<TransactionRecord> get currentMonthExpenses =>
      currentMonthTransactions.where((t) => t.isExpense).toList();

  List<TransactionRecord> get currentMonthIncome =>
      currentMonthTransactions.where((t) => t.isIncome).toList();

  double get totalIncomeThisMonth => _sum(currentMonthIncome);

  double get totalExpensesThisMonth => _sum(currentMonthExpenses);

  double get netSavingsThisMonth =>
      totalIncomeThisMonth - totalExpensesThisMonth;

  Map<String, double> get categoryTotalsThisMonth =>
      _categoryTotals(currentMonthExpenses);

  Map<String, double> get incomeCategoryTotalsThisMonth =>
      _categoryTotals(currentMonthIncome);

  List<TransactionRecord> getTransactionsForMonth(DateTime month) =>
      forRange(monthRange(month));

  // ---- Shared reporting engine (Dashboard + History + Reports) ----

  double _sum(Iterable<TransactionRecord> txs) =>
      txs.fold(0.0, (s, t) => s + t.amount);

  Map<String, double> _categoryTotals(Iterable<TransactionRecord> txs) {
    final totals = <String, double>{};
    for (final t in txs) {
      totals[t.category] = (totals[t.category] ?? 0) + t.amount;
    }
    return totals;
  }

  PeriodSummary summarizeRange(DateTimeRange range, {String? label}) {
    final txs = forRange(range);
    final incomeTxs = txs.where((t) => t.isIncome).toList();
    final expenseTxs = txs.where((t) => t.isExpense).toList();
    return PeriodSummary(
      label: label ?? DateFormat('d MMM yyyy').format(range.start),
      range: range,
      income: _sum(incomeTxs),
      expenses: _sum(expenseTxs),
      expenseCategoryTotals: _categoryTotals(expenseTxs),
      incomeCategoryTotals: _categoryTotals(incomeTxs),
      transactions: txs,
    );
  }

  /// Compares two explicit ranges (the caller decides what "previous" means:
  /// the previous calendar month/quarter/year for calendar-aligned periods,
  /// or an equal-length preceding window for a custom range).
  PeriodComparison compareRanges(DateTimeRange current, DateTimeRange previous,
      {String? currentLabel, String? previousLabel}) {
    return PeriodComparison(
      current: summarizeRange(current, label: currentLabel),
      previous: summarizeRange(previous, label: previousLabel),
    );
  }

  List<TrendPoint> trendForRange(
      DateTimeRange range, TrendGranularity granularity) {
    final order = <DateTime>[];
    final buckets = <DateTime, TrendPoint>{};
    var cursor = _bucketStart(range.start, granularity);
    while (!cursor.isAfter(range.end)) {
      order.add(cursor);
      buckets[cursor] = TrendPoint(
          label: _bucketLabel(cursor, granularity), income: 0, expenses: 0);
      cursor = _nextBucket(cursor, granularity);
    }
    for (final t in forRange(range)) {
      final key = _bucketStart(t.date, granularity);
      final existing = buckets[key];
      if (existing == null) continue;
      buckets[key] = TrendPoint(
        label: existing.label,
        income: existing.income + (t.isIncome ? t.amount : 0),
        expenses: existing.expenses + (t.isExpense ? t.amount : 0),
      );
    }
    return order.map((k) => buckets[k]!).toList();
  }

  DateTime _bucketStart(DateTime d, TrendGranularity g) {
    switch (g) {
      case TrendGranularity.day:
        return DateTime(d.year, d.month, d.day);
      case TrendGranularity.month:
        return DateTime(d.year, d.month, 1);
      case TrendGranularity.year:
        return DateTime(d.year, 1, 1);
    }
  }

  DateTime _nextBucket(DateTime bucketStart, TrendGranularity g) {
    switch (g) {
      case TrendGranularity.day:
        return bucketStart.add(const Duration(days: 1));
      case TrendGranularity.month:
        return DateTime(bucketStart.year, bucketStart.month + 1, 1);
      case TrendGranularity.year:
        return DateTime(bucketStart.year + 1, 1, 1);
    }
  }

  String _bucketLabel(DateTime d, TrendGranularity g) {
    switch (g) {
      case TrendGranularity.day:
        return DateFormat('d MMM').format(d);
      case TrendGranularity.month:
        return DateFormat('MMM yy').format(d);
      case TrendGranularity.year:
        return DateFormat('yyyy').format(d);
    }
  }

  /// Real per-month history (replaces the old version, which reused a single
  /// flat manually-entered income figure for every month).
  List<PeriodSummary> getMonthlyHistory() {
    if (_cash.isEmpty) return [];
    final Map<String, DateTimeRange> ranges = {};
    for (final t in _cash) {
      final key = DateFormat('yyyy-MM').format(t.date);
      ranges.putIfAbsent(
          key, () => monthRange(DateTime(t.date.year, t.date.month, 1)));
    }
    final summaries = ranges.values
        .map((range) => summarizeRange(range,
            label: DateFormat('MMMM yyyy').format(range.start)))
        .toList();
    summaries.sort((a, b) => b.range.start.compareTo(a.range.start));
    return summaries;
  }

  /// Month-by-month net savings and running cumulative balance (all-time
  /// net worth as of each month's end), for the Quarterly/Yearly/All-Time
  /// report trend charts. The cumulative balance is always computed from
  /// the very first recorded month - not rebased to zero at [range]'s
  /// start - since a balance is a running total, not a per-period figure;
  /// [range] only decides which months are returned, not how the balance
  /// is computed.
  List<MonthlyTrendPoint> monthlyTrendForRange(DateTimeRange range) {
    final ascending = getMonthlyHistory().reversed.toList();
    double running = 0;
    final points = <MonthlyTrendPoint>[];
    for (final m in ascending) {
      running += m.netSavings;
      points.add(MonthlyTrendPoint(
        month: m.range.start,
        label: DateFormat('MMM yy').format(m.range.start),
        netSavings: m.netSavings,
        cumulativeBalance: running,
      ));
    }
    final rangeStartMonth = DateTime(range.start.year, range.start.month, 1);
    return points
        .where((p) =>
            !p.month.isBefore(rangeStartMonth) && !p.month.isAfter(range.end))
        .toList();
  }

  // ---- Planned/budget amounts (Dashboard only) ----

  static const _budgetExpenseKey = 'budget_expense_categories';
  static const _budgetIncomeKey = 'budget_income_categories';
  Map<String, double> _plannedExpense = {};
  Map<String, double> _plannedIncome = {};

  Future<void> _loadPlannedAmounts() async {
    _plannedExpense = _decodeBudgetMap(_prefs.getString(_budgetExpenseKey));
    _plannedIncome = _decodeBudgetMap(_prefs.getString(_budgetIncomeKey));
  }

  Map<String, double> _decodeBudgetMap(String? raw) {
    if (raw == null) return {};
    try {
      final decoded = json.decode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, (v as num).toDouble()));
    } catch (_) {
      return {};
    }
  }

  double plannedAmountFor(TransactionType type, String category) =>
      (type == TransactionType.expense
          ? _plannedExpense
          : _plannedIncome)[category] ??
      0;

  Future<void> setPlannedAmount(
      TransactionType type, String category, double amount) async {
    final map =
        type == TransactionType.expense ? _plannedExpense : _plannedIncome;
    map[category] = amount;
    await _prefs.setString(
      type == TransactionType.expense ? _budgetExpenseKey : _budgetIncomeKey,
      json.encode(map),
    );
    notifyListeners();
  }

  // ---- Ledger (per-contact debt tracking) ----

  /// Categories that represent a debt moving between the user and a contact.
  /// Sign convention below is keyed off the category name itself, not the
  /// stored [TransactionRecord.type], so it's unaffected by any historically
  /// mis-typed rows (e.g. 'Debt Paid' used to live under income).
  static const List<String> debtCategories = [
    'Debt Given',
    'Debt back',
    'Debt taken',
    'Debt Paid',
  ];

  List<TransactionRecord> get ledgerTransactions => _all
      .where((t) =>
          debtCategories.contains(t.category) &&
          (t.contact?.trim().isNotEmpty ?? false))
      .toList();

  List<String> get ledgerContacts {
    final names = ledgerTransactions
        .map((t) => t.contact!.trim())
        .toSet()
        .toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return names;
  }

  List<TransactionRecord> transactionsForContact(String contact) {
    final normalized = contact.trim().toLowerCase();
    final txs = ledgerTransactions
        .where((t) => t.contact!.trim().toLowerCase() == normalized)
        .toList();
    txs.sort((a, b) => b.date.compareTo(a.date));
    return txs;
  }

  /// Positive = contact owes the user; negative = the user owes the contact.
  double netReceivableForContact(String contact) {
    var total = 0.0;
    for (final t in transactionsForContact(contact)) {
      switch (t.category) {
        case 'Debt Given':
          total += t.amount;
          break;
        case 'Debt back':
          total -= t.amount;
          break;
        case 'Debt taken':
          total -= t.amount;
          break;
        case 'Debt Paid':
          total += t.amount;
          break;
      }
    }
    return total;
  }

  List<LedgerContactSummary> get ledgerSummaries => ledgerContacts
      .map((c) => LedgerContactSummary(
            contact: c,
            netReceivable: netReceivableForContact(c),
            transactions: transactionsForContact(c),
          ))
      .toList();
}
