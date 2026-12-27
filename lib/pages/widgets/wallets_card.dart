import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/wallet.dart';
import '../../providers/finance_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';
import '../../utils/wallet_style.dart';
import '../wallets_page.dart';

/// Shows the manually-tracked wallets as a row of tappable app logos, plus a
/// computed "Cash in Hand" total (all-time net worth minus what's sitting in
/// the other wallets) underneath. Tapping a logo replaces the whole row with
/// that wallet's balance; tapping the balance opens the edit dialog, and the
/// back arrow returns to the logo row.
class WalletsCard extends StatefulWidget {
  const WalletsCard({super.key});

  @override
  State<WalletsCard> createState() => _WalletsCardState();
}

class _WalletsCardState extends State<WalletsCard> {
  String? _activeWalletId;

  void _selectWallet(String id) => setState(() => _activeWalletId = id);
  void _clearSelection() => setState(() => _activeWalletId = null);

  @override
  Widget build(BuildContext context) {
    return Consumer2<FinanceProvider, WalletProvider>(
      builder: (context, financeProvider, walletProvider, child) {
        if (walletProvider.isLoading) return const SizedBox.shrink();
        final wallets = walletProvider.wallets;
        final cashInHand =
            financeProvider.totalNetWorth - walletProvider.totalWalletBalance;

        Wallet? activeWallet;
        for (final w in wallets) {
          if (w.id == _activeWalletId) {
            activeWallet = w;
            break;
          }
        }

        return Card(
          child: Padding(
            padding: EdgeInsets.all(Responsive.padding(context)),
            child: Column(
              children: [
                _WalletsHeader(onTap: () => _openWalletsPage(context)),
                SizedBox(height: Responsive.spacing(context)),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (child, animation) => ScaleTransition(
                    scale: animation,
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                  child: activeWallet == null
                      ? Row(
                          key: const ValueKey('grid'),
                          children: wallets
                              .map((w) => Expanded(
                                    child: _LogoChip(
                                      key: ValueKey(w.id),
                                      wallet: w,
                                      onTap: () => _selectWallet(w.id),
                                    ),
                                  ))
                              .toList(),
                        )
                      : _WalletDetailRow(
                          key: ValueKey('detail-${activeWallet.id}'),
                          wallet: activeWallet,
                          onTapAmount: () => _editBalance(
                              context, walletProvider, activeWallet!),
                          onBack: _clearSelection,
                        ),
                ),
                SizedBox(height: Responsive.spacing(context)),
                Divider(color: AppTheme.accentColor),
                _CashInHandRow(amount: cashInHand),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _editBalance(
      BuildContext context, WalletProvider provider, Wallet wallet) async {
    final controller =
        TextEditingController(text: wallet.balance.toStringAsFixed(0));
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Edit ${wallet.name} Balance'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(prefixText: 'Rs. '),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final value = double.tryParse(controller.text.trim());
              Navigator.pop(dialogContext, value);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null) {
      await provider.updateBalance(wallet.id, result);
    }
  }

  void _openWalletsPage(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const WalletsPage()),
    );
  }
}

class _WalletsHeader extends StatelessWidget {
  final VoidCallback onTap;

  const _WalletsHeader({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Wallets',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Tooltip(
              message: 'Manage wallets',
              child: Icon(
                Icons.tune,
                color: AppTheme.textColor.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right,
              color: AppTheme.textColor.withValues(alpha: 0.45),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoChip extends StatelessWidget {
  final Wallet wallet;
  final VoidCallback onTap;

  const _LogoChip({
    super.key,
    required this.wallet,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: walletColorFor(wallet.colorValue),
            child: Icon(
              walletIconFor(wallet.iconKey),
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(height: 4),
          // Shrinks a long name to fit instead of cutting it off.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              wallet.name,
              maxLines: 1,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-width replacement for the logo grid once a wallet is selected: its
/// name/icon for context, its balance (tap to edit), and a back arrow.
class _WalletDetailRow extends StatelessWidget {
  final Wallet wallet;
  final VoidCallback onTapAmount;
  final VoidCallback onBack;

  const _WalletDetailRow({
    super.key,
    required this.wallet,
    required this.onTapAmount,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final color = walletColorFor(wallet.colorValue);
    return SizedBox(
      width: double.infinity,
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color,
            child: Icon(walletIconFor(wallet.iconKey),
                color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              wallet.name,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          InkWell(
            onTap: onTapAmount,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Text(
                NumberFormat.currency(
                  symbol: 'Rs. ',
                  locale: 'en_PK',
                  decimalDigits: 0,
                ).format(wallet.balance),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppTheme.accentColor,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: onBack,
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child:
                  Icon(Icons.arrow_back, size: 32, color: AppTheme.textColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _CashInHandRow extends StatelessWidget {
  final double amount;
  const _CashInHandRow({required this.amount});

  @override
  Widget build(BuildContext context) {
    final isNegative = amount < 0;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: Responsive.smallSpacing(context)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Cash in Hand',
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          Text(
            NumberFormat.currency(
              symbol: 'Rs. ',
              locale: 'en_PK',
              decimalDigits: 0,
            ).format(amount),
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color:
                      isNegative ? AppTheme.errorColor : AppTheme.incomeColor,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }
}
