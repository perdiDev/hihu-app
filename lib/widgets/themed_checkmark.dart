import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/app_theme_preset.dart';
import 'neko_cat_art.dart';

/// Checkbox indicator that physically adapts its geometry to the active
/// [AppCheckShape] (circle, square, rounded square, diamond, heart, or cat paw).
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

    if (checkShape == AppCheckShape.heart) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            switchInCurve: Curves.easeOutCubic,
            child: Icon(
              checked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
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
                        Icons.check_rounded,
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
              Icons.check_rounded,
              size: size * 0.65,
              color: _iconColor,
            )
          : null,
    );
  }
}
