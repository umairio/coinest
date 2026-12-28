import 'package:flutter/material.dart';

import '../../models/wallet.dart';
import '../../utils/banks.dart';
import '../../utils/wallet_style.dart';

/// A wallet's bank logo cropped to a circle, or its chosen icon on its colour.
class WalletAvatar extends StatelessWidget {
  const WalletAvatar({super.key, required this.wallet, this.radius = 22});

  final Wallet wallet;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final bank = bankFor(wallet.name, wallet.iconKey);
    if (bank != null) return BankLogo(bank: bank, radius: radius);
    return CircleAvatar(
      radius: radius,
      backgroundColor: walletColorFor(wallet.colorValue),
      child: Icon(walletIconFor(wallet.iconKey),
          color: Colors.white, size: radius),
    );
  }
}

class BankLogo extends StatelessWidget {
  const BankLogo({super.key, required this.bank, this.radius = 22});

  final Bank bank;
  final double radius;

  @override
  Widget build(BuildContext context) {
    // The circle crops the square image itself, so no square edge can show.
    return ClipOval(
      child: Image.asset(bank.asset,
          width: radius * 2, height: radius * 2, fit: BoxFit.cover),
    );
  }
}
