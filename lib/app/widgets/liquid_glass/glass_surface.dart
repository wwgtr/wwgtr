import 'package:flutter/material.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

/// A reusable "liquid glass" surface. Renders through
/// `liquid_glass_renderer`'s real shader-based refraction (a true optical
/// bend of whatever sits behind the shape, plus its own specular highlight)
/// instead of a plain `BackdropFilter` blur — the earlier hand-rolled
/// version only tinted a blurred backdrop, which stayed invisible over the
/// app's flat-colored screens. The real renderer draws its highlight and
/// bevel regardless of what's behind it, so the glass reads as glass even
/// on a solid background.
///
/// All shapes share the single [LiquidGlassLayer] installed once around the
/// whole app in `main.dart`, so the backdrop is sampled once per frame no
/// matter how many `GlassSurface`s are on screen.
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

  /// Kept for API compatibility with existing call sites. The real blur
  /// ("frost") is now a property of the shared [LiquidGlassLayer] in
  /// `main.dart`, not of each individual shape.
  final double blur;
  final Color? tint;

  /// Kept for API compatibility; the shader draws its own rim/bevel
  /// highlight, so a hand-drawn border is no longer needed.
  final bool border;

  /// Kept for API compatibility; superseded by the shader's own specular
  /// highlight, which (unlike the old static gradient) responds to the
  /// device's actual lighting model instead of being a fixed overlay.
  final bool sheen;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final tintColor =
        tint ??
        (dark
            ? Colors.white.withValues(alpha: 0.10)
            : Colors.white.withValues(alpha: 0.22));
    final resolved = borderRadius.resolve(Directionality.of(context));
    final radius = resolved.topLeft.x;

    return LiquidGlass.auto(
      shape: LiquidRoundedSuperellipse(borderRadius: radius),
      appearance: LiquidGlassAppearance(tint: tintColor),
      child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
    );
  }
}
