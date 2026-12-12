import 'dart:ui';

import 'package:flutter/material.dart';

/// A reusable "liquid glass" surface: a frosted, blurred backdrop with a
/// soft tint, a bright rim highlight and a slow drifting sheen, built from
/// stock Flutter primitives (no platform-specific or Kotlin code — this is
/// the native Flutter equivalent of the liquid-glass look used elsewhere).
class GlassSurface extends StatefulWidget {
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
  final bool sheen;
  final EdgeInsetsGeometry? padding;

  @override
  State<GlassSurface> createState() => _GlassSurfaceState();
}

class _GlassSurfaceState extends State<GlassSurface>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final tint =
        widget.tint ??
        (dark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.white.withValues(alpha: 0.35));
    final rim = dark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.white.withValues(alpha: 0.65);

    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: widget.blur, sigmaY: widget.blur),
        child: Container(
          padding: widget.padding,
          decoration: BoxDecoration(
            color: tint,
            borderRadius: widget.borderRadius,
            border: widget.border ? Border.all(color: rim, width: 0.8) : null,
          ),
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              if (widget.sheen)
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final t = _controller.value;
                        return DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: widget.borderRadius,
                            gradient: LinearGradient(
                              begin: Alignment(-1 + 2 * t, -1),
                              end: Alignment(0 + 2 * t, 1),
                              colors: [
                                Colors.transparent,
                                (dark ? Colors.white : Colors.white).withValues(
                                  alpha: dark ? 0.05 : 0.18,
                                ),
                                Colors.transparent,
                              ],
                              stops: const [0.35, 0.5, 0.65],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              if (widget.child != null) widget.child!,
            ],
          ),
        ),
      ),
    );
  }
}
