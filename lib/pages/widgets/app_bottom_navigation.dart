import 'package:flutter/material.dart';
import '../../utils/theme.dart';

/// A compact floating dock with a visible label for every destination.
class AppBottomNavigation extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const AppBottomNavigation({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  static const _destinations = [
    (
      icon: Icons.space_dashboard_outlined,
      active: Icons.space_dashboard_rounded,
      label: 'Dashboard'
    ),
    (icon: Icons.add_rounded, active: Icons.add_rounded, label: 'Add'),
    (
      icon: Icons.history_rounded,
      active: Icons.history_rounded,
      label: 'History'
    ),
    (
      icon: Icons.bar_chart_rounded,
      active: Icons.bar_chart_rounded,
      label: 'Reports'
    ),
    (
      icon: Icons.receipt_long_outlined,
      active: Icons.receipt_long_rounded,
      label: 'Ledger'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = Duration(milliseconds: reduceMotion ? 0 : 200);

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Align(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppTheme.secondaryColor,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                  color: AppTheme.borderColor.withValues(alpha: 0.65)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Row(
                children: List.generate(_destinations.length, (index) {
                  final destination = _destinations[index];
                  final selected = selectedIndex == index;
                  final isAdd = index == 1;
                  final color =
                      selected ? AppTheme.accentColor : AppTheme.mutedTextColor;

                  return Expanded(
                    child: Semantics(
                      selected: selected,
                      button: true,
                      label: destination.label,
                      onTap: () => onSelected(index),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => onSelected(index),
                          borderRadius: BorderRadius.circular(20),
                          excludeFromSemantics: true,
                          child: AnimatedContainer(
                            duration: duration,
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(
                                vertical: 10, horizontal: 2),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppTheme.accentColor.withValues(alpha: 0.1)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: ExcludeSemantics(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedContainer(
                                    duration: duration,
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: isAdd
                                          ? AppTheme.accentColor
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: Icon(
                                      selected
                                          ? destination.active
                                          : destination.icon,
                                      size: 23,
                                      color:
                                          isAdd ? AppTheme.primaryColor : color,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  AnimatedDefaultTextStyle(
                                    duration: duration,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: color,
                                    ),
                                    child: Text(destination.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
