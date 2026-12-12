import 'dart:ui';

import 'package:flutter/material.dart';

/// A reusable "liquid glass" surface: a frosted, blurred backdrop with a
/// soft tint and a bright rim highlight, built from stock Flutter
/// primitives (no platform-specific or Kotlin code — this is the native
/// Flutter equivalent of the liquid-glass look used elsewhere).
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.blur = 18,
    this.tint,
    this.border = true,
    this.sheen = true,
    this.padding,
  });

  final Widget? child;
  final BorderRadiusGeometry borderRadius;
  final double blur;
  final Color? tint;
  final bool border;

  /// Kept for API compatibility; the highlight is a static gradient rather
  /// than a continuously-running animation so this surface never keeps a
  /// screen's animations busy (costly on battery, and it breaks widget
  /// tests that wait for animations to settle).
  final bool sheen;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final tint =
        this.tint ??
        (dark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.white.withValues(alpha: 0.35));
    final rim = dark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.white.withValues(alpha: 0.65);

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          decoration: BoxDecoration(
            color: tint,
            borderRadius: borderRadius,
            border: border ? Border.all(color: rim, width: 0.8) : null,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              gradient: sheen
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: dark ? 0.05 : 0.16),
                        Colors.transparent,
                      ],
                      stops: const [0, 0.5],
                    )
                  : null,
            ),
            child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
          ),
        ),
      ),
    );
  }
}
