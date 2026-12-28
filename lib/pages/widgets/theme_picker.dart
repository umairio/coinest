import 'package:flutter/material.dart';

import '../../utils/theme.dart';

/// Settings control for choosing the theme: a swatch each, four to a row.
class ThemePicker extends StatelessWidget {
  const ThemePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = ThemeSettings.instance;
    final label = Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11);

    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => LayoutBuilder(
        builder: (context, box) => Wrap(
          runSpacing: 12,
          children: [
            for (final p in appPalettes)
              SizedBox(
                width: box.maxWidth / 4,
                child: Semantics(
                  button: true,
                  selected: p.id == settings.themeId,
                  child: InkWell(
                    onTap: () => settings.save(p.id),
                    borderRadius: BorderRadius.circular(14),
                    child: Column(
                      children: [
                        const SizedBox(height: 4),
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: p.background,
                            border: Border.all(
                              color: p.id == settings.themeId
                                  ? p.accent
                                  : AppTheme.textColor.withValues(alpha: 0.15),
                              width: p.id == settings.themeId ? 2.5 : 1,
                            ),
                          ),
                          padding: const EdgeInsets.all(9),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                                shape: BoxShape.circle, color: p.accent),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(p.name,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: p.id == settings.themeId
                                ? label?.copyWith(
                                    color: AppTheme.textColor,
                                    fontWeight: FontWeight.w700)
                                : label),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
