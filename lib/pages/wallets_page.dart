import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/wallet.dart';
import '../providers/finance_provider.dart';
import '../providers/wallet_provider.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';
import '../utils/banks.dart';
import '../utils/wallet_style.dart';
import 'widgets/bank_name_field.dart';
import 'widgets/wallet_avatar.dart';

class WalletsPage extends StatelessWidget {
  const WalletsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wallets'),
        backgroundColor: AppTheme.accentColor,
        foregroundColor: AppTheme.primaryColor,
      ),
      body: Consumer2<FinanceProvider, WalletProvider>(
        builder: (context, financeProvider, walletProvider, child) {
          if (walletProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final wallets = walletProvider.wallets;
          final cashInHand =
              financeProvider.totalNetWorth - walletProvider.totalWalletBalance;

          return ListView(
            padding: EdgeInsets.all(Responsive.padding(context)),
            children: [
              _WalletTotalsCard(
                walletTotal: walletProvider.totalWalletBalance,
                cashInHand: cashInHand,
              ),
              SizedBox(height: Responsive.spacing(context)),
              if (wallets.isEmpty)
                _EmptyWalletsCard(
                  onAdd: () => _showWalletDialog(context, walletProvider),
                )
              else ...[
                if (wallets.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text('Drag the handle to reorder wallets',
                        style: Theme.of(context).textTheme.bodySmall),
                  ),
                ReorderableListView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  onReorderItem: walletProvider.moveWallet,
                  children: [
                    for (final (i, wallet) in wallets.indexed)
                      _WalletTile(
                        key: ValueKey(wallet.id),
                        wallet: wallet,
                        index: i,
                        onEdit: () => _showWalletDialog(
                          context,
                          walletProvider,
                          wallet: wallet,
                        ),
                        onDelete: () =>
                            _confirmDelete(context, walletProvider, wallet),
                      ),
                  ],
                ),
              ],
              SizedBox(height: Responsive.spacing2(context) * 2),
            ],
          );
        },
      ),
      floatingActionButton: Consumer<WalletProvider>(
        builder: (context, provider, child) {
          return FloatingActionButton(
            onPressed: () => _showWalletDialog(context, provider),
            backgroundColor: AppTheme.accentColor,
            child: Icon(Icons.add, color: AppTheme.primaryColor),
          );
        },
      ),
    );
  }

  Future<void> _showWalletDialog(
    BuildContext context,
    WalletProvider provider, {
    Wallet? wallet,
  }) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: wallet?.name ?? '');
    var selectedIconKey = wallet?.iconKey ?? 'account_balance_wallet';
    var selectedColorValue = wallet?.colorValue ?? 0xFF00BFA5;

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: Text(wallet == null ? 'Add Wallet' : 'Edit Wallet'),
                content: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BankNameField(
                          controller: nameController,
                          onPicked: (bank) => setDialogState(
                              () => selectedIconKey = bank.iconKey),
                          onTyped: () => setDialogState(() {
                            // The picked logo goes with the picked name.
                            if (selectedIconKey.startsWith('bank:')) {
                              selectedIconKey = 'account_balance_wallet';
                            }
                          }),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Icon / Logo',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: walletIconOptions.map((option) {
                            final selected = option.key == selectedIconKey;
                            return Tooltip(
                              message: option.label,
                              child: InkWell(
                                onTap: () => setDialogState(
                                  () => selectedIconKey = option.key,
                                ),
                                borderRadius: BorderRadius.circular(24),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? walletColorFor(selectedColorValue)
                                            .withValues(alpha: 0.18)
                                        : AppTheme.secondaryColor,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: selected
                                          ? walletColorFor(selectedColorValue)
                                          : AppTheme.textColor
                                              .withValues(alpha: 0.25),
                                      width: selected ? 2 : 1,
                                    ),
                                  ),
                                  child: Icon(
                                    option.icon,
                                    color: selected
                                        ? walletColorFor(selectedColorValue)
                                        : AppTheme.textColor,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Color',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: walletColorValues.map((colorValue) {
                            final color = walletColorFor(colorValue);
                            final selected = colorValue == selectedColorValue;
                            return InkWell(
                              onTap: () => setDialogState(
                                () => selectedColorValue = colorValue,
                              ),
                              borderRadius: BorderRadius.circular(22),
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: selected
                                        ? Colors.white
                                        : Colors.transparent,
                                    width: 3,
                                  ),
                                  boxShadow: selected
                                      ? [
                                          BoxShadow(
                                            color:
                                                color.withValues(alpha: 0.35),
                                            blurRadius: 10,
                                          ),
                                        ]
                                      : null,
                                ),
                                child: selected
                                    ? const Icon(
                                        Icons.check,
                                        color: Colors.white,
                                        size: 18,
                                      )
                                    : null,
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;

                      final name = nameController.text.trim();
                      if (wallet == null) {
                        await provider.addWallet(
                          name: name,
                          iconKey: selectedIconKey,
                          colorValue: selectedColorValue,
                        );
                      } else {
                        await provider.updateWallet(
                          wallet.copyWith(
                            name: name,
                            iconKey: selectedIconKey,
                            colorValue: selectedColorValue,
                          ),
                        );
                      }

                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext);
                      }
                    },
                    child: const Text('Save'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      nameController.dispose();
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WalletProvider provider,
    Wallet wallet,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${wallet.name}?'),
        content: const Text(
          'This removes the wallet and its manually-entered balance from the wallet list. '
          'Your transaction history will not be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await provider.deleteWallet(wallet.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${wallet.name} deleted'),
        backgroundColor: AppTheme.errorColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _WalletTotalsCard extends StatelessWidget {
  final double walletTotal;
  final double cashInHand;

  const _WalletTotalsCard({
    required this.walletTotal,
    required this.cashInHand,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(
      symbol: 'Rs. ',
      locale: 'en_PK',
      decimalDigits: 0,
    );
    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Column(
          children: [
            _AmountRow(
              label: 'Wallet Total',
              amount: currency.format(walletTotal),
              color: AppTheme.accentColor,
            ),
            Divider(color: AppTheme.accentColor),
            _AmountRow(
              label: 'Cash in Hand',
              amount: currency.format(cashInHand),
              color:
                  cashInHand < 0 ? AppTheme.errorColor : AppTheme.incomeColor,
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletTile extends StatelessWidget {
  final Wallet wallet;
  final int index;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _WalletTile({
    super.key,
    required this.wallet,
    required this.index,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(
      symbol: 'Rs. ',
      locale: 'en_PK',
      decimalDigits: 0,
    );
    return Card(
      margin: EdgeInsets.only(bottom: Responsive.smallSpacing(context)),
      child: ListTile(
        onTap: onEdit,
        leading: WalletAvatar(wallet: wallet, radius: 20),
        title: Text(
          wallet.name,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        subtitle: Text(
          '${bankFor(wallet.name, wallet.iconKey) == null ? '${walletIconLabelFor(wallet.iconKey)}  |  ' : ''}${currency.format(wallet.balance)}',
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit',
            ),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline),
              color: AppTheme.errorColor,
              tooltip: 'Delete',
            ),
            ReorderableDragStartListener(
              index: index,
              child: const Padding(
                padding: EdgeInsets.fromLTRB(4, 8, 0, 8),
                child: Icon(Icons.drag_handle),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyWalletsCard extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyWalletsCard({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Column(
          children: [
            Icon(
              Icons.account_balance_wallet,
              size: Responsive.iconSize(context) * 2,
              color: AppTheme.accentColor,
            ),
            SizedBox(height: Responsive.spacing(context)),
            Text(
              'No wallets yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            SizedBox(height: Responsive.smallSpacing(context)),
            ElevatedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Add Wallet'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  final String label;
  final String amount;
  final Color color;

  const _AmountRow({
    required this.label,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: Responsive.smallSpacing(context)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyLarge),
          Text(
            amount,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }
}
