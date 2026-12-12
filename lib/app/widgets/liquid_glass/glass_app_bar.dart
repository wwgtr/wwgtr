import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:my_quran/app/widgets/liquid_glass/glass_surface.dart';

/// Drop-in replacement for [AppBar] with a liquid-glass background instead
/// of a flat Material surface. Mirrors the subset of [AppBar]'s API used
/// across the app.
class GlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GlassAppBar({
    super.key,
    this.title,
    this.actions,
    this.bottom,
    this.centerTitle,
    this.elevation,
    this.backgroundColor,
    this.flexibleSpace,
    this.systemOverlayStyle,
    this.titleSpacing,
  });

  final Widget? title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final bool? centerTitle;
  final double? elevation;
  final Color? backgroundColor;
  final Widget? flexibleSpace;
  final SystemUiOverlayStyle? systemOverlayStyle;
  final double? titleSpacing;

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: title,
      actions: actions,
      bottom: bottom,
      centerTitle: centerTitle,
      titleSpacing: titleSpacing,
      systemOverlayStyle: systemOverlayStyle,
      backgroundColor: backgroundColor ?? Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      flexibleSpace:
          flexibleSpace ??
          const GlassSurface(
            borderRadius: BorderRadius.zero,
            border: false,
            blur: 22,
          ),
    );
  }
}
