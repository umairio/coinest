import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/wallet.dart';
import '../services/database_helper.dart';

/// Manages the manually-entered wallet balances (Alfalah, JazzCash, EasyPaisa,
/// Savings, Nayapay). "Cash in Hand" is not stored here — it's derived from
/// [FinanceProvider.totalNetWorth] minus [totalWalletBalance].
class WalletProvider with ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  List<Wallet> _wallets = [];
  bool _isLoading = true;

  WalletProvider() {
    _loadAll();
  }

  bool get isLoading => _isLoading;

  List<Wallet> get wallets => List.unmodifiable(_wallets);

  double get totalWalletBalance => _wallets.fold(0.0, (s, w) => s + w.balance);

  Future<void> _loadAll() async {
    _wallets = await _dbHelper.getAllWallets();
    _isLoading = false;
    notifyListeners();
  }

  /// Re-reads wallets after a backup restore.
  Future<void> reload() => _loadAll();

  Future<void> updateBalance(String id, double balance) async {
    await _dbHelper.updateWalletBalance(id, balance);
    await _loadAll();
  }

  Future<void> addWallet({
    required String name,
    required String iconKey,
    required int colorValue,
    double balance = 0,
  }) async {
    final nextSortOrder = _wallets.isEmpty
        ? 0
        : _wallets
                .map((wallet) => wallet.sortOrder)
                .reduce((a, b) => a > b ? a : b) +
            1;
    final wallet = Wallet(
      id: const Uuid().v4(),
      name: name,
      balance: balance,
      sortOrder: nextSortOrder,
      iconKey: iconKey,
      colorValue: colorValue,
    );
    await _dbHelper.insertWallet(wallet);
    await _loadAll();
  }

  Future<void> updateWallet(Wallet wallet) async {
    await _dbHelper.updateWallet(wallet);
    await _loadAll();
  }

  /// Moves a wallet in the list; [to] counts from the list without it. Shown
  /// everywhere in this order.
  Future<void> moveWallet(int from, int to) async {
    final list = [..._wallets];
    list.insert(to, list.removeAt(from));
    _wallets = [
      for (final (i, wallet) in list.indexed) wallet.copyWith(sortOrder: i)
    ];
    // Shown at once, so that a dropped row does not jump back while saving.
    notifyListeners();
    for (final wallet in _wallets) {
      await _dbHelper.updateWallet(wallet);
    }
  }

  Future<void> deleteWallet(String id) async {
    await _dbHelper.deleteWallet(id);
    await _loadAll();
  }
}
