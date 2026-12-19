import 'package:flutter/material.dart';
import '../models/app_theme_preset.dart';
import '../theme/app_theme.dart';
import 'neko_cat_art.dart';
import 'themed_checkmark.dart';

/// Faithful miniature mock of the app screen rendered using a given
/// [AppPalette] and [AppShapeTokens]. Used both in the 6-theme gallery (so
/// users preview the physical shape before entering customization) and pinned
/// at the top of the Theme Customizer.
class ThemeMiniAppPreview extends StatelessWidget {
  const ThemeMiniAppPreview({
    super.key,
    required this.palette,
    required this.shape,
    this.compact = false,
  });

  final AppPalette palette;
  final AppShapeTokens shape;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isMochi = shape.preset == AppThemePreset.mochi;
    final hasCat = shape.preset.hasCat;
    final isFloating = shape.navStyle == AppNavStyle.floatingPill;
    final scaledCardRadius =
        compact ? (shape.cardRadius * 0.55).clamp(2.0, 14.0) : shape.cardRadius;
    final scaledBorder =
        compact ? (shape.borderWidth * 0.85).clamp(0.8, 1.8) : shape.borderWidth;
    final scaledOffset = compact
        ? Offset(shape.shadowOffset.dx * 0.65, shape.shadowOffset.dy * 0.65)
        : shape.shadowOffset;
    final scaledBlur = compact ? shape.shadowBlur * 0.5 : shape.shadowBlur;

    Decoration miniCardDeco({Color? fill, bool showShadow = true}) {
      final shadows = (showShadow && (scaledBlur > 0 || scaledOffset != Offset.zero))
          ? <BoxShadow>[
              BoxShadow(
                color: palette.shadowColor,
                offset: scaledOffset,
                blurRadius: scaledBlur,
                spreadRadius: compact ? 0 : shape.shadowSpread,
              ),
            ]
          : null;
      if (shape.beveled) {
        return ShapeDecoration(
          color: fill ?? palette.surface,
          shape: BeveledRectangleBorder(
            borderRadius: BorderRadius.circular(scaledCardRadius),
            side: BorderSide(color: palette.hairline, width: scaledBorder),
          ),
          shadows: shadows,
        );
      }
      return BoxDecoration(
        color: fill ?? palette.surface,
        borderRadius: BorderRadius.circular(scaledCardRadius),
        border: Border.all(color: palette.hairline, width: scaledBorder),
        boxShadow: shadows,
      );
    }

    final double taskPadV = compact ? 5 : 9;
    final double taskPadH = compact ? 6 : 11;
    final double checkSize = compact ? 11 : 17;

    Widget taskRow(String title, bool done) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: taskPadH, vertical: taskPadV),
        decoration: miniCardDeco(),
        child: Row(
          children: [
            ThemedCheckmark(
              checked: done,
              checkShape: shape.checkShape,
              ringColor: palette.accent,
              fillColor: palette.accent,
              size: checkSize,
              strokeWidth: compact ? 1.4 : 1.75,
            ),
            SizedBox(width: compact ? 5 : 9),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compact ? 9 : 13,
                  fontWeight: FontWeight.w500,
                  color: done ? palette.textMuted : palette.textPrimary,
                  decoration: done ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
            if (!compact && !done)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: shape.beveled
                    ? ShapeDecoration(
                        color: palette.accent.withValues(alpha: 0.14),
                        shape: BeveledRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(shape.chipRadius.clamp(2, 6)),
                        ),
                      )
                    : BoxDecoration(
                        color: palette.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(shape.chipRadius),
                      ),
                child: Text(
                  hasCat
                      ? 'Meow'
                      : isMochi
                          ? 'Today ♡'
                          : 'Today',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: palette.accent,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    Widget miniNavBar() {
      final items = <IconData>[
        Icons.check_circle_rounded,
        Icons.calendar_today_outlined,
        Icons.widgets_outlined,
        Icons.settings_outlined,
      ];
      final row = Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (var i = 0; i < items.length; i++)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 5 : 11,
                vertical: compact ? 2.5 : 5,
              ),
              decoration: i == 0
                  ? (shape.beveled
                      ? ShapeDecoration(
                          color: palette.accent.withValues(alpha: 0.16),
                          shape: BeveledRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              compact ? 3 : shape.navIndicatorRadius,
                            ),
                          ),
                        )
                      : BoxDecoration(
                          color: palette.accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(
                            compact ? 4 : shape.navIndicatorRadius,
                          ),
                        ))
                  : null,
              child: Icon(
                items[i],
                size: compact ? 10 : 16,
                color: i == 0 ? palette.accent : palette.textMuted,
              ),
            ),
        ],
      );

      if (isFloating) {
        final bar = Container(
          padding: EdgeInsets.symmetric(vertical: compact ? 3.5 : 7),
          decoration: miniCardDeco(fill: palette.surface),
          child: row,
        );
        return Padding(
          padding: EdgeInsets.fromLTRB(
            compact ? 6 : 12,
            0,
            compact ? 6 : 12,
            compact ? 5 : 10,
          ),
          child: hasCat
              ? Stack(
                  clipBehavior: Clip.none,
                  children: [
                    bar,
                    Positioned(
                      right: compact ? 8 : 18,
                      top: compact ? -15 : -24,
                      child: NekoPeekingCat(
                        width: compact ? 24 : 38,
                        furColor: palette.surface,
                        outlineColor: palette.textPrimary,
                        accentColor: palette.accent,
                        happyEyes: !compact,
                      ),
                    ),
                  ],
                )
              : bar,
        );
      }

      return Container(
        padding: EdgeInsets.symmetric(vertical: compact ? 4 : 8),
        decoration: BoxDecoration(
          color: palette.surface,
          border: Border(
            top: BorderSide(color: palette.hairline, width: scaledBorder),
          ),
        ),
        child: row,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: palette.canvas,
        borderRadius: BorderRadius.circular(compact ? 10 : 18),
        border: Border.all(
          color: palette.hairline.withValues(alpha: compact ? 0.9 : 1.0),
          width: compact ? 1 : 1.25,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              compact ? 8 : 14,
              compact ? 7 : 13,
              compact ? 8 : 14,
              compact ? 5 : 8,
            ),
            child: Row(
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      hasCat
                          ? 'Meow Tasks'
                          : isMochi
                              ? 'My Day ♡'
                              : 'My Tasks',
                      style: TextStyle(
                        fontFamily: shape.headingFontFamily,
                        fontSize: compact ? 10 : 16,
                        fontWeight: shape.preset == AppThemePreset.brutalist
                            ? FontWeight.w800
                            : FontWeight.w700,
                        letterSpacing: -0.3,
                        color: palette.textPrimary,
                      ),
                    ),
                    if (hasCat && !compact) ...[
                      const SizedBox(width: 6),
                      NekoPeekingCat(
                        width: 24,
                        furColor: palette.surface,
                        outlineColor: palette.textPrimary,
                        accentColor: palette.accent,
                        showPaws: false,
                      ),
                    ],
                  ],
                ),
                const Spacer(),
                Container(
                  width: compact ? 14 : 24,
                  height: compact ? 14 : 24,
                  decoration: shape.beveled
                      ? ShapeDecoration(
                          color: palette.accent,
                          shape: BeveledRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              compact ? 3 : 6,
                            ),
                          ),
                        )
                      : BoxDecoration(
                          color: palette.accent,
                          borderRadius: BorderRadius.circular(
                            compact
                                ? (shape.buttonRadius * 0.4).clamp(2.0, 99.0)
                                : shape.buttonRadius.clamp(2.0, 99.0),
                          ),
                        ),
                  child: Icon(
                    Icons.add_rounded,
                    size: compact ? 10 : 15,
                    color: palette.onAccent,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 12),
            child: Column(
              children: [
                taskRow(
                  hasCat
                      ? 'Feed kitty'
                      : isMochi
                          ? 'Drink water'
                          : 'Ship theme picker',
                  false,
                ),
                SizedBox(height: compact ? 4 : 7),
                taskRow(
                  hasCat
                      ? 'Cuddle nap'
                      : isMochi
                          ? 'Stretch break'
                          : 'Review widget',
                  true,
                ),
              ],
            ),
          ),
          SizedBox(height: hasCat ? (compact ? 14 : 24) : (compact ? 6 : 12)),
          miniNavBar(),
        ],
      ),
    );
  }
}
