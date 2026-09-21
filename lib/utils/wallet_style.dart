import 'package:flutter/material.dart';

class WalletIconOption {
  final String key;
  final IconData icon;
  final String label;

  const WalletIconOption({
    required this.key,
    required this.icon,
    required this.label,
  });
}

const walletIconOptions = [
  WalletIconOption(
    key: 'account_balance_wallet',
    icon: Icons.account_balance_wallet,
    label: 'Wallet',
  ),
  WalletIconOption(
    key: 'account_balance',
    icon: Icons.account_balance,
    label: 'Bank',
  ),
  WalletIconOption(
    key: 'smartphone',
    icon: Icons.smartphone,
    label: 'Mobile',
  ),
  WalletIconOption(
    key: 'savings',
    icon: Icons.savings,
    label: 'Savings',
  ),
  WalletIconOption(
    key: 'credit_card',
    icon: Icons.credit_card,
    label: 'Card',
  ),
  WalletIconOption(
    key: 'payments',
    icon: Icons.payments,
    label: 'Cash',
  ),
  WalletIconOption(
    key: 'home',
    icon: Icons.home,
    label: 'Home',
  ),
  WalletIconOption(
    key: 'work',
    icon: Icons.work,
    label: 'Work',
  ),
  WalletIconOption(
    key: 'currency_exchange',
    icon: Icons.currency_exchange,
    label: 'Exchange',
  ),
  WalletIconOption(
    key: 'diamond',
    icon: Icons.diamond,
    label: 'Asset',
  ),
];

const walletColorValues = [
  0xFF00BFA5,
  0xFF2E9E4F,
  0xFFE01F27,
  0xFF8B1E3F,
  0xFFC9A227,
  0xFF1976D2,
  0xFF7B1FA2,
  0xFFEF6C00,
  0xFF546E7A,
  0xFF5D4037,
];

IconData walletIconFor(String iconKey) {
  for (final option in walletIconOptions) {
    if (option.key == iconKey) return option.icon;
  }
  return Icons.account_balance_wallet;
}

String walletIconLabelFor(String iconKey) {
  for (final option in walletIconOptions) {
    if (option.key == iconKey) return option.label;
  }
  return 'Wallet';
}

Color walletColorFor(int colorValue) => Color(colorValue);
