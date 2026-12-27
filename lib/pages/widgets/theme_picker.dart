import 'package:flutter/material.dart';

import '../../utils/theme.dart';

/// Settings control for choosing the theme.
class ThemePicker extends StatelessWidget {
  const ThemePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = ThemeSettings.instance;

    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final p in appPalettes)
            ChoiceChip(
              avatar: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.accent,
                  border: Border.all(color: p.background, width: 4),
                ),
                child: const SizedBox.expand(),
              ),
              showCheckmark: false,
              label: Text(p.name),
              selected: p.id == settings.themeId,
              onSelected: (_) => settings.save(p.id),
            ),
        ],
      ),
    );
  }
}
