import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/app_theme_preset.dart';
import 'dino_character_art.dart';
import 'neko_cat_art.dart';
import 'theme_shape_art.dart';

/// Checkbox indicator that physically adapts its geometry to the active
/// [AppCheckShape].
class ThemedCheckmark extends StatelessWidget {
  const ThemedCheckmark({
    super.key,
    required this.checked,
    required this.checkShape,
    required this.ringColor,
    required this.fillColor,
    this.size = 20,
    this.strokeWidth = 1.75,
  });

  final bool checked;
  final AppCheckShape checkShape;
  final Color ringColor;
  final Color fillColor;
  final double size;
  final double strokeWidth;

  Color get _iconColor => fillColor.computeLuminance() > 0.56
      ? const Color(0xFF151514)
      : Colors.white;

  @override
  Widget build(BuildContext context) {
    if (checkShape == AppCheckShape.dinoFoot) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            switchInCurve: Curves.easeOutCubic,
            child: DinoFootprintCheck(
              key: ValueKey<bool>(checked),
              checked: checked,
              ringColor: ringColor,
              fillColor: fillColor,
              size: size,
              strokeWidth: strokeWidth,
            ),
          ),
        ),
      );
    }

    if (checkShape == AppCheckShape.star) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            switchInCurve: Curves.easeOutCubic,
            child: AuroraStarCheck(
              key: ValueKey<bool>(checked),
              checked: checked,
              ringColor: ringColor,
              fillColor: fillColor,
              size: size + 1,
              strokeWidth: strokeWidth,
            ),
          ),
        ),
      );
    }

    if (checkShape == AppCheckShape.paw) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            switchInCurve: Curves.easeOutCubic,
            child: NekoPawPrint(
              key: ValueKey<bool>(checked),
              checked: checked,
              ringColor: ringColor,
              fillColor: fillColor,
              size: size,
              strokeWidth: strokeWidth,
            ),
          ),
        ),
      );
    }

    if (checkShape == AppCheckShape.flower) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            switchInCurve: Curves.easeOutCubic,
            child: BloomFlowerCheck(
              key: ValueKey<bool>(checked),
              checked: checked,
              ringColor: ringColor,
              fillColor: fillColor,
              centerColor: _iconColor,
              size: size + 1,
              strokeWidth: strokeWidth,
            ),
          ),
        ),
      );
    }

    if (checkShape == AppCheckShape.leaf) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            switchInCurve: Curves.easeOutCubic,
            child: PetalLeafCheck(
              key: ValueKey<bool>(checked),
              checked: checked,
              ringColor: ringColor,
              fillColor: fillColor,
              veinColor: _iconColor,
              size: size,
              strokeWidth: strokeWidth,
            ),
          ),
        ),
      );
    }

    if (checkShape == AppCheckShape.pixel) {
      return AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        width: size,
        height: size,
        decoration: ShapeDecoration(
          color: checked ? fillColor : Colors.transparent,
          shape: PixelCornerBorder(
            step: (size * 0.14).clamp(1.5, 3.0),
            side: BorderSide(
              color: checked ? fillColor : ringColor,
              width: strokeWidth + 0.35,
            ),
          ),
        ),
        child: checked
            ? Icon(
                LucideIcons.check,
                size: size * 0.68,
                color: _iconColor,
              )
            : null,
      );
    }

    if (checkShape == AppCheckShape.glowCircle) {
      return AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: checked ? fillColor : Colors.transparent,
          border: Border.all(
            color: checked ? fillColor : ringColor,
            width: strokeWidth * 0.85,
          ),
          boxShadow: checked
              ? [
                  BoxShadow(
                    color: fillColor.withValues(alpha: 0.45),
                    blurRadius: 7,
                    spreadRadius: 0.5,
                  ),
                ]
              : null,
        ),
        child: checked
            ? Icon(
                LucideIcons.check,
                size: size * 0.64,
                color: _iconColor,
              )
            : null,
      );
    }

    if (checkShape == AppCheckShape.clayCircle) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final baseSurface = Theme.of(context).colorScheme.surface;
      final highlight = isDark
          ? shiftColorLightness(baseSurface, 0.10)
          : Colors.white.withValues(alpha: 0.90);
      final shade = isDark
          ? Colors.black.withValues(alpha: 0.50)
          : shiftColorLightness(baseSurface, -0.16).withValues(alpha: 0.72);
      return AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: checked ? fillColor : baseSurface,
          border: Border.all(
            color: checked
                ? fillColor
                : ringColor.withValues(alpha: isDark ? 0.35 : 0.45),
            width: 0.9,
          ),
          boxShadow: checked
              ? [
                  BoxShadow(
                    color: fillColor.withValues(alpha: 0.32),
                    offset: const Offset(0, 2),
                    blurRadius: 4,
                  ),
                ]
              : [
                  BoxShadow(
                    color: highlight,
                    offset: const Offset(-1.5, -1.5),
                    blurRadius: 3,
                  ),
                  BoxShadow(
                    color: shade,
                    offset: const Offset(2, 2),
                    blurRadius: 4,
                  ),
                ],
        ),
        child: checked
            ? Icon(
                LucideIcons.check,
                size: size * 0.62,
                color: _iconColor,
              )
            : null,
      );
    }

    if (checkShape == AppCheckShape.heart) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            switchInCurve: Curves.easeOutCubic,
            child: Icon(
              checked ? LucideIcons.heart : LucideIcons.heart,
              key: ValueKey<bool>(checked),
              size: size + 1,
              color: checked ? fillColor : ringColor,
            ),
          ),
        ),
      );
    }

    if (checkShape == AppCheckShape.diamond) {
      final innerSize = size * 0.78;
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Transform.rotate(
            angle: math.pi / 4,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              width: innerSize,
              height: innerSize,
              decoration: BoxDecoration(
                color: checked ? fillColor : Colors.transparent,
                borderRadius: BorderRadius.circular(2.5),
                border: Border.all(
                  color: checked ? fillColor : ringColor,
                  width: strokeWidth,
                ),
              ),
              child: checked
                  ? Transform.rotate(
                      angle: -math.pi / 4,
                      child: Icon(
                        LucideIcons.check,
                        size: size * 0.58,
                        color: _iconColor,
                      ),
                    )
                  : null,
            ),
          ),
        ),
      );
    }

    final isCircle = checkShape == AppCheckShape.circle;
    final radius = checkShape == AppCheckShape.square ? 2.0 : 5.5;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle ? null : BorderRadius.circular(radius),
        color: checked ? fillColor : Colors.transparent,
        border: Border.all(
          color: checked ? fillColor : ringColor,
          width: checkShape == AppCheckShape.square
              ? strokeWidth + 0.25
              : strokeWidth,
        ),
      ),
      child: checked
          ? Icon(
              LucideIcons.check,
              size: size * 0.65,
              color: _iconColor,
            )
          : null,
    );
  }
}
