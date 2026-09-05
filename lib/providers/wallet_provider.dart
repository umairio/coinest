import 'package:flutter/material.dart';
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

  Future<void> updateBalance(String id, double balance) async {
    await _dbHelper.updateWalletBalance(id, balance);
    await _loadAll();
  }
}
