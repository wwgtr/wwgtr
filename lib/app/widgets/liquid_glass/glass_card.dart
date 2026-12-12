import 'package:flutter/material.dart';

import 'package:my_quran/app/widgets/liquid_glass/glass_surface.dart';

/// Drop-in replacement for [Card] that renders a liquid-glass surface
/// instead of a flat Material card. Mirrors the subset of [Card]'s API
/// actually used across the app (color, shape, elevation, margin,
/// clipBehavior, child) so it can be swapped in without touching call
/// sites' parameters.
class GlassCard extends StatefulWidget {
  const GlassCard({
    super.key,
    this.color,
    this.shape,
    this.elevation,
    this.margin,
    this.clipBehavior,
    this.child,
  });

  final Color? color;
  final ShapeBorder? shape;
  final double? elevation;
  final EdgeInsetsGeometry? margin;
  final Clip? clipBehavior;
  final Widget? child;

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  double _pressed = 0;

  BorderRadius _radiusFromShape(ShapeBorder? shape) {
    if (shape is RoundedRectangleBorder && shape.borderRadius is BorderRadius) {
      return shape.borderRadius as BorderRadius;
    }
    return const BorderRadius.all(Radius.circular(18));
  }

  @override
  Widget build(BuildContext context) {
    final radius = _radiusFromShape(widget.shape);
    return Padding(
      padding: widget.margin ?? const EdgeInsets.all(4),
      child: AnimatedScale(
        scale: 1 - (_pressed * 0.012),
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Listener(
          onPointerDown: (_) => setState(() => _pressed = 1),
          onPointerUp: (_) => setState(() => _pressed = 0),
          onPointerCancel: (_) => setState(() => _pressed = 0),
          child: GlassSurface(
            borderRadius: radius,
            tint: widget.color,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
