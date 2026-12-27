import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../utils/theme.dart';

/// A floating glass dock. It swells above and below the selected destination,
/// and the swell travels when the selection changes. The glow does not travel:
/// it fades out where it was and in on the new destination.
class AppBottomNavigation extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const AppBottomNavigation({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  /// How far the dock bulges past each flat edge.
  static const _swell = 6.0;

  static const _destinations = [
    (
      icon: Icons.space_dashboard_outlined,
      active: Icons.space_dashboard_rounded,
      label: 'Dashboard'
    ),
    (
      icon: Icons.history_rounded,
      active: Icons.history_rounded,
      label: 'History'
    ),
    (icon: Icons.add_rounded, active: Icons.add_rounded, label: 'Add'),
    (
      icon: Icons.receipt_long_outlined,
      active: Icons.receipt_long_rounded,
      label: 'Ledger'
    ),
    (
      icon: Icons.bar_chart_rounded,
      active: Icons.bar_chart_rounded,
      label: 'Reports'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = Duration(milliseconds: reduceMotion ? 0 : 420);
    final labelStyle = Theme.of(context).textTheme.labelSmall!;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Align(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: TweenAnimationBuilder<List<double>>(
            tween: _GlowTween([
              for (var i = 0; i < _destinations.length; i++)
                i == selectedIndex ? 1 : 0,
            ]),
            duration: duration,
            builder: (context, glows, _) => TweenAnimationBuilder<double>(
              tween: Tween(end: selectedIndex.toDouble()),
              duration: duration,
              curve: Curves.easeInOutCubicEmphasized,
              builder: (context, position, items) {
                final dock =
                    _DockShape((position + 0.5) / _destinations.length, _swell);
                return CustomPaint(
                  painter: _DockShadow(dock),
                  child: ClipPath(
                    clipper: dock,
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                      child: CustomPaint(
                          painter: _DockGlass(dock, glows), child: items),
                    ),
                  ),
                );
              },
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: _swell),
                child: Row(
                  children: List.generate(_destinations.length, (index) {
                    final destination = _destinations[index];
                    final selected = selectedIndex == index;
                    final color = selected
                        ? AppTheme.accentColor
                        : AppTheme.mutedTextColor;

                    return Expanded(
                      child: Semantics(
                        selected: selected,
                        button: true,
                        label: destination.label,
                        onTap: () => onSelected(index),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onSelected(index),
                          excludeFromSemantics: true,
                          child: ExcludeSemantics(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              // Icon and name grow together.
                              child: AnimatedScale(
                                duration: duration,
                                curve: Curves.easeOutBack,
                                scale: selected ? 1.2 : 1,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      selected
                                          ? destination.active
                                          : destination.icon,
                                      size: 24,
                                      color: color,
                                      shadows: selected
                                          ? [
                                              Shadow(
                                                  color: AppTheme.accentColor,
                                                  blurRadius: 16)
                                            ]
                                          : null,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      destination.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: labelStyle.copyWith(
                                        fontSize: 11,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: color,
                                      ),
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
      ),
    );
  }
}

class _GlowTween extends Tween<List<double>> {
  _GlowTween(List<double> end) : super(end: end);

  @override
  List<double> lerp(double t) => [
        for (var i = 0; i < end!.length; i++) lerpDouble(begin![i], end![i], t)!
      ];
}

/// A rounded dock whose top and bottom edges bulge around [center] (0 to 1 of
/// the width).
class _DockShape extends CustomClipper<Path> {
  const _DockShape(this.center, this.swell);

  final double center;
  final double swell;

  static const _radius = 28.0;

  @override
  Path getClip(Size size) {
    // How far the rounded corner pulls the edge inward at [x].
    double corner(double x) {
      final d = _radius - math.min(x, size.width - x);
      return d <= 0 ? 0 : _radius - math.sqrt(_radius * _radius - d * d);
    }

    final cx = 6 + center * (size.width - 12);
    final spread = size.width * 0.08;
    // The distance from the top, and from the bottom, to the edge at [x].
    double inset(double x) =>
        swell + corner(x) - swell * math.exp(-math.pow((x - cx) / spread, 2));

    final path = Path()..moveTo(0, inset(0));
    for (var x = 2.0; x < size.width; x += 2) {
      path.lineTo(x, inset(x));
    }
    path.lineTo(size.width, inset(size.width));
    for (var x = size.width; x > 0; x -= 2) {
      path.lineTo(x, size.height - inset(x));
    }
    return path
      ..lineTo(0, size.height - inset(0))
      ..close();
  }

  @override
  bool shouldReclip(_DockShape old) =>
      old.center != center || old.swell != swell;
}

class _DockShadow extends CustomPainter {
  const _DockShadow(this.shape);

  final _DockShape shape;

  @override
  void paint(Canvas canvas, Size size) {
    // Outer blur only, so neither shadow darkens or tints the glass itself.
    canvas.drawPath(
      shape.getClip(size),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 14),
    );
  }

  @override
  bool shouldRepaint(_DockShadow old) => shape.shouldReclip(old.shape);
}

class _DockGlass extends CustomPainter {
  _DockGlass(this.shape, this.glows) : palette = AppTheme.palette;

  final AppPalette palette;

  final _DockShape shape;

  /// Glow strength (0 to 1) of each destination.
  final List<double> glows;

  /// Many small steps down to nothing, so the light has no visible boundary.
  static Shader _feather(Offset center, double radius, double strength) {
    const falloff = [1.0, 0.82, 0.55, 0.3, 0.12, 0.03, 0.0];
    return RadialGradient(
      colors: [
        for (final f in falloff)
          AppTheme.accentColor.withValues(alpha: f * strength),
      ],
      stops: const [0, 0.17, 0.33, 0.5, 0.67, 0.84, 1],
    ).createShader(Rect.fromCircle(center: center, radius: radius));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = shape.getClip(size);
    Paint stroke(double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;

    // Clear glass: almost no tint, so what is behind shows through, and its
    // shape comes from the light it catches.
    final bounds = Offset.zero & size;
    Color white(double alpha) => Colors.white.withValues(alpha: alpha);
    Shader light(List<double> alphas, List<double> stops,
            {Alignment begin = Alignment.topCenter,
            Alignment end = Alignment.bottomCenter}) =>
        LinearGradient(
          begin: begin,
          end: end,
          colors: [for (final a in alphas) white(a)],
          stops: stops,
        ).createShader(bounds);

    // Sheen: brighter near the top and bottom edges, clear in the middle.
    canvas.drawPath(path,
        Paint()..shader = light([0.14, 0.03, 0.02, 0.09], [0, 0.35, 0.7, 1]));
    // Thickness: a soft band of light just inside the edge.
    canvas.drawPath(
      path,
      stroke(10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
        ..shader = light([0.12, 0.02, 0.08], [0, 0.5, 1]),
    );
    // Rim: a sharp line, brightest at opposite corners.
    canvas.drawPath(
      path,
      stroke(2)
        ..shader = light([0.45, 0.11, 0.05, 0.3], [0, 0.3, 0.65, 1],
            begin: const Alignment(-0.6, -1.6), end: const Alignment(0.6, 1.6)),
    );

    for (var i = 0; i < glows.length; i++) {
      final strength = glows[i].clamp(0.0, 1.0);
      if (strength == 0) continue;
      final center = Offset(6 + (i + 0.5) / glows.length * (size.width - 12),
          size.height / 2 - 6);

      canvas.drawPath(
          path, Paint()..shader = _feather(center, 64, 0.34 * strength));
      // Light caught by the rim: a soft bleed under a fine bright line.
      canvas.drawPath(
        path,
        stroke(9)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5)
          ..shader = _feather(center, 74, 0.7 * strength),
      );
      canvas.drawPath(
          path, stroke(1.6)..shader = _feather(center, 84, strength));
    }
  }

  @override
  bool shouldRepaint(_DockGlass old) =>
      old.palette != palette ||
      shape.shouldReclip(old.shape) ||
      !listEquals(old.glows, glows);
}
