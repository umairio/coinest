import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/transaction_record.dart';
import '../models/wallet.dart';
import '../utils/categories.dart';
import '../utils/theme.dart';
import 'database_helper.dart';

/// Full backup of everything the app stores, as one JSON document. CSV export
/// covers transactions only; this also covers wallets (so each transaction's
/// wallet link survives), planned amounts, custom categories and the reminder
/// setting.
class BackupService {
  static const _version = 1;
  static const notificationsKey = 'notifications_enabled';
  static const _stringKeys = [
    'budget_expense_categories',
    'budget_income_categories',
    ThemeSettings.themeKey,
  ];
  static const _listKeys = [
    Categories.customExpenseCategoriesKey,
    Categories.customIncomeCategoriesKey,
  ];

  Future<String> createBackup(SharedPreferences prefs) async {
    final db = DatabaseHelper.instance;
    final transactions = await db.getAllTransactions();
    final wallets = await db.getAllWallets();
    return jsonEncode({
      'app': 'coinest',
      'version': _version,
      'transactions': [for (final t in transactions) t.toMap()],
      'wallets': [for (final w in wallets) w.toMap()],
      'preferences': {
        for (final key in [..._stringKeys, ..._listKeys, notificationsKey])
          if (prefs.containsKey(key)) key: prefs.get(key),
      },
    });
  }

  /// Replaces all current data with the backup. The whole document is parsed
  /// before anything is written, so a bad file throws a [FormatException] and
  /// leaves the current data as it was.
  Future<void> restoreBackup(String source, SharedPreferences prefs) async {
    final List<TransactionRecord> transactions;
    final List<Wallet> wallets;
    final strings = <String, String>{};
    final lists = <String, List<String>>{};
    bool? notifications;
    try {
      final data = jsonDecode(source) as Map<String, dynamic>;
      if (data['app'] != 'coinest' || data['version'] != _version) {
        throw const FormatException('Not a Coinest backup file');
      }
      transactions = [
        for (final map in data['transactions'] as List)
          TransactionRecord.fromMap(map as Map<String, dynamic>),
      ];
      wallets = [
        for (final map in data['wallets'] as List)
          Wallet.fromMap(map as Map<String, dynamic>),
      ];
      final saved = data['preferences'] as Map<String, dynamic>;
      for (final key in _stringKeys) {
        if (saved[key] != null) strings[key] = saved[key] as String;
      }
      for (final key in _listKeys) {
        if (saved[key] != null) {
          lists[key] = List<String>.from(saved[key] as List);
        }
      }
      notifications = saved[notificationsKey] as bool?;
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('The backup file is damaged');
    }

    await DatabaseHelper.instance.replaceAll(transactions, wallets);

    for (final key in [..._stringKeys, ..._listKeys, notificationsKey]) {
      await prefs.remove(key);
    }
    for (final entry in strings.entries) {
      await prefs.setString(entry.key, entry.value);
    }
    for (final entry in lists.entries) {
      await prefs.setStringList(entry.key, entry.value);
    }
    if (notifications != null) {
      await prefs.setBool(notificationsKey, notifications);
    }
  }
}
