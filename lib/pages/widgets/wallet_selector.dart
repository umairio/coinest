import 'package:flutter/material.dart';

import '../../models/wallet.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';
import '../../utils/wallet_style.dart';
import '../../utils/banks.dart';
import 'wallet_avatar.dart';

class WalletSelector extends StatelessWidget {
  final List<Wallet> wallets;
  final String? selectedWalletId;
  final ValueChanged<String?> onChanged;

  const WalletSelector({
    super.key,
    required this.wallets,
    required this.selectedWalletId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final spacing = Responsive.smallSpacing(context);

    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      children: [
        _WalletSelectorItem(
          label: 'CIH',
          semanticLabel: 'Cash in Hand (no wallet selected)',
          icon: Icons.wallet,
          color: AppTheme.accentColor,
          selected: selectedWalletId == null,
          onTap: () => onChanged(null),
        ),
        ...wallets.map(
          (wallet) => _WalletSelectorItem(
            label: wallet.name,
            icon: walletIconFor(wallet.iconKey),
            bank: bankFor(wallet.name, wallet.iconKey),
            color: walletColorFor(wallet.colorValue),
            selected: wallet.id == selectedWalletId,
            onTap: () => onChanged(wallet.id),
          ),
        ),
      ],
    );
  }
}

class _WalletSelectorItem extends StatelessWidget {
  final String label;
  final String? semanticLabel;
  final IconData icon;
  final Bank? bank;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _WalletSelectorItem({
    required this.label,
    this.semanticLabel,
    required this.icon,
    this.bank,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: selected
              ? AppTheme.textColor
              : AppTheme.textColor.withValues(alpha: 0.72),
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        );

    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel ?? label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 72,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (bank != null)
                      Opacity(
                        opacity: selected ? 1 : 0.45,
                        child: BankLogo(bank: bank!, radius: 23),
                      )
                    else
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        curve: Curves.easeOut,
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                              selected ? color : color.withValues(alpha: 0.16),
                          border: Border.all(
                            color: selected
                                ? color
                                : AppTheme.textColor.withValues(alpha: 0.14),
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Icon(
                          icon,
                          size: 22,
                          color: selected ? Colors.white : color,
                        ),
                      ),
                    if (selected)
                      Positioned(
                        right: -2,
                        top: -2,
                        child: Container(
                          width: 17,
                          height: 17,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: color, width: 1.5),
                          ),
                          child: Icon(
                            Icons.check,
                            size: 11,
                            color: color,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: labelStyle,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
