import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../models/app_theme_preset.dart';
import '../theme/app_theme.dart';
import 'dino_character_art.dart';
import 'neko_cat_art.dart';
import 'theme_shape_art.dart';
import 'themed_checkmark.dart';

/// Faithful miniature mock of the app screen rendered using a given
/// [AppPalette] and [AppShapeTokens]. Used both in the theme gallery (so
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
    final showsDino = shape.showsDino;
    final hasDino = shape.preset.hasDino;
    final hasCat = shape.preset.hasCat;
    final hasFlower = shape.preset.hasFlower;
    final isFrosted = shape.preset.isFrosted;
    final isClay = shape.preset.isClay;
    final isPixel = shape.preset.isPixel;
    final isPetal = shape.preset.isPetal;
    final isAurora = shape.preset.isAurora;
    final isRetro = shape.preset.isRetro;
    final isFloating = shape.navStyle == AppNavStyle.floatingPill;
    final scaledCardRadius =
        compact ? (shape.cardRadius * 0.55).clamp(2.0, 14.0) : shape.cardRadius;
    final scaledBorder =
        compact ? (shape.borderWidth * 0.85).clamp(0.8, 1.8) : shape.borderWidth;
    final scaledOffset = compact
        ? Offset(shape.shadowOffset.dx * 0.65, shape.shadowOffset.dy * 0.65)
        : shape.shadowOffset;
    final scaledBlur = compact ? shape.shadowBlur * 0.5 : shape.shadowBlur;

    Decoration miniCardDeco({
      Color? fill,
      bool showShadow = true,
      bool recessed = false,
      double? radiusOverride,
    }) {
      final r = radiusOverride ?? scaledCardRadius;
      if (isFrosted || isClay || hasFlower || isPixel || isPetal || isAurora || isRetro) {
        return shape.cardDecoration(
          palette,
          radiusOverride: isPixel ? (compact ? 2.5 : 4.0) : r,
          colorOverride: fill,
          borderWidthOverride: isPixel ? (compact ? 1.5 : 2.0) : scaledBorder,
          showShadow: showShadow,
          recessed: recessed,
        );
      }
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
            borderRadius: BorderRadius.circular(r),
            side: BorderSide(color: palette.hairline, width: scaledBorder),
          ),
          shadows: shadows,
        );
      }
      return BoxDecoration(
        color: fill ?? palette.surface,
        borderRadius: BorderRadius.circular(r),
        border: Border.all(color: palette.hairline, width: scaledBorder),
        boxShadow: shadows,
      );
    }

    final double taskPadV = compact ? 5 : 9;
    final double taskPadH = compact ? 6 : 11;
    final double checkSize = compact ? 11 : 17;

    Widget taskRow(String title, bool done) {
      final rowContent = Container(
        padding: EdgeInsets.symmetric(horizontal: taskPadH, vertical: taskPadV),
        decoration: miniCardDeco(recessed: done && isClay),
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
                    : isPixel
                        ? ShapeDecoration(
                            color: palette.accent.withValues(alpha: 0.16),
                            shape: PixelCornerBorder(
                              step: 2,
                              side: BorderSide(color: palette.hairline, width: 1),
                            ),
                          )
                        : isPetal
                            ? BoxDecoration(
                                color: palette.accent.withValues(alpha: 0.14),
                                borderRadius: AppShapeTokens.leafBorderRadius(
                                  major: 10,
                                  minor: 3,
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
                          : hasFlower
                              ? 'Today ✿'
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

      if (isFrosted) {
        return CustomPaint(
          foregroundPainter: SpecularBorderPainter(
            radius: scaledCardRadius,
            strokeWidth: 0.9,
            highlightColor: palette.isDark
                ? Colors.white.withValues(alpha: 0.30)
                : Colors.white.withValues(alpha: 0.88),
            shadowEdgeColor: palette.hairline.withValues(
              alpha: palette.isDark ? 0.14 : 0.24,
            ),
          ),
          child: rowContent,
        );
      }
      return rowContent;
    }

    Widget miniNavBar() {
      final items = <IconData>[
        LucideIcons.circleCheck,
        LucideIcons.calendar,
        LucideIcons.layoutGrid,
        LucideIcons.settings,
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
                      : isPixel
                          ? ShapeDecoration(
                              color: palette.accent.withValues(alpha: 0.20),
                              shape: PixelCornerBorder(
                                step: compact ? 1.5 : 2.0,
                                side: BorderSide(
                                  color: palette.hairline,
                                  width: compact ? 1.0 : 1.5,
                                ),
                              ),
                            )
                          : isPetal
                              ? BoxDecoration(
                                  color: palette.accent.withValues(alpha: 0.16),
                                  borderRadius: AppShapeTokens.leafBorderRadius(
                                    major: compact ? 7 : 12,
                                    minor: compact ? 2 : 3.5,
                                  ),
                                )
                              : isClay
                                  ? BoxDecoration(
                                      color: palette.surface,
                                      borderRadius: BorderRadius.circular(999),
                                      boxShadow: [
                                        BoxShadow(
                                          color: palette.isDark
                                              ? shiftColorLightness(
                                                  palette.canvas,
                                                  0.09,
                                                )
                                              : Colors.white
                                                  .withValues(alpha: 0.88),
                                          offset: const Offset(-1.5, -1.5),
                                          blurRadius: 3,
                                        ),
                                        BoxShadow(
                                          color: palette.isDark
                                              ? Colors.black
                                                  .withValues(alpha: 0.42)
                                              : shiftColorLightness(
                                                  palette.canvas,
                                                  -0.14,
                                                ).withValues(alpha: 0.7),
                                          offset: const Offset(1.5, 1.5),
                                          blurRadius: 3,
                                        ),
                                      ],
                                    )
                                  : isFrosted || hasFlower
                                      ? BoxDecoration(
                                          color: palette.accent
                                              .withValues(alpha: 0.18),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          boxShadow: isFrosted
                                              ? [
                                                  BoxShadow(
                                                    color: palette.accent
                                                        .withValues(alpha: 0.25),
                                                    blurRadius: 6,
                                                  ),
                                                ]
                                              : null,
                                        )
                                      : BoxDecoration(
                                          color: palette.accent
                                              .withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(
                                            compact
                                                ? 4
                                                : shape.navIndicatorRadius,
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
        final navR = isFrosted
            ? (compact ? 14.0 : 28.0)
            : isPetal
                ? (compact ? 12.0 : 24.0)
                : (compact ? 14.0 : 999.0);
        Widget bar = Container(
          padding: EdgeInsets.symmetric(vertical: compact ? 3.5 : 7),
          decoration: miniCardDeco(radiusOverride: navR),
          child: row,
        );
        if (isFrosted) {
          bar = ClipRRect(
            borderRadius: BorderRadius.circular(navR),
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: compact ? 6 : 10,
                sigmaY: compact ? 6 : 10,
              ),
              child: CustomPaint(
                foregroundPainter: SpecularBorderPainter(
                  radius: navR,
                  strokeWidth: 0.9,
                  highlightColor: palette.isDark
                      ? Colors.white.withValues(alpha: 0.32)
                      : Colors.white.withValues(alpha: 0.90),
                  shadowEdgeColor: palette.hairline.withValues(
                    alpha: palette.isDark ? 0.14 : 0.24,
                  ),
                ),
                child: bar,
              ),
            ),
          );
        }
        return Padding(
          padding: EdgeInsets.fromLTRB(
            compact ? 6 : 12,
            0,
            compact ? 6 : 12,
            compact ? 5 : 10,
          ),
          child: showsDino
              ? Stack(
                  clipBehavior: Clip.none,
                  children: [
                    bar,
                    Positioned(
                      right: compact ? 7 : 16,
                      top: compact ? -17 : -28,
                      child: DinoPeekingArt(
                        width: compact ? 24 : 40,
                        expression: compact
                            ? DinoExpression.happy
                            : DinoExpression.playful,
                      ),
                    ),
                  ],
                )
              : hasCat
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
              : hasFlower
                  ? Stack(
                      clipBehavior: Clip.none,
                      children: [
                        bar,
                        Positioned(
                          right: compact ? 7 : 16,
                          top: compact ? -10 : -15,
                          child: BloomFlowerArt(
                            size: compact ? 18 : 28,
                            petalColor: palette.surface,
                            accentColor: palette.accent,
                            outlineColor: palette.hairline,
                            centerColor: palette.onAccent,
                          ),
                        ),
                      ],
                    )
                  : bar,
        );
      }

      if (isPixel) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            compact ? 5 : 10,
            0,
            compact ? 5 : 10,
            compact ? 5 : 9,
          ),
          child: Container(
            padding: EdgeInsets.symmetric(vertical: compact ? 3.5 : 7),
            decoration: miniCardDeco(radiusOverride: compact ? 2.5 : 4.0),
            child: row,
          ),
        );
      }

      return Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: EdgeInsets.symmetric(vertical: compact ? 4 : 8),
            decoration: BoxDecoration(
              color: palette.surface,
              border: Border(
                top: BorderSide(color: palette.hairline, width: scaledBorder),
              ),
            ),
            child: row,
          ),
          if (showsDino)
            Positioned(
              right: compact ? 6 : 14,
              top: compact ? -16 : -26,
              child: DinoPeekingArt(
                width: compact ? 22 : 36,
                expression: DinoExpression.happy,
              ),
            ),
        ],
      );
    }

    Widget addButton() {
      final double btnSize = compact ? 15 : 26;
      final Decoration deco;
      if (shape.beveled) {
        deco = ShapeDecoration(
          color: palette.accent,
          shape: BeveledRectangleBorder(
            borderRadius: BorderRadius.circular(compact ? 3 : 6),
          ),
        );
      } else if (hasFlower) {
        deco = ShapeDecoration(
          color: palette.accent,
          shape: const ScallopedFlowerBorder(petals: 8, depth: 0.16),
        );
      } else if (isPixel) {
        deco = ShapeDecoration(
          color: palette.accent,
          shape: PixelCornerBorder(
            step: compact ? 2.0 : 3.0,
            side: BorderSide(
              color: palette.hairline,
              width: compact ? 1.0 : 1.5,
            ),
          ),
          shadows: [
            BoxShadow(
              color: palette.hairline,
              offset: Offset(compact ? 1.5 : 2.0, compact ? 1.5 : 2.0),
              blurRadius: 0,
            ),
          ],
        );
      } else if (isPetal) {
        deco = BoxDecoration(
          color: palette.accent,
          borderRadius: AppShapeTokens.leafBorderRadius(
            major: compact ? 7 : 12,
            minor: compact ? 2 : 4,
          ),
        );
      } else {
        deco = BoxDecoration(
          color: palette.accent,
          borderRadius: BorderRadius.circular(
            compact
                ? (shape.buttonRadius * 0.4).clamp(2.0, 99.0)
                : shape.buttonRadius.clamp(2.0, 99.0),
          ),
        );
      }

      return Container(
        width: btnSize,
        height: btnSize,
        decoration: deco,
        child: Icon(
          isPixel ? LucideIcons.plus : LucideIcons.plus,
          size: compact ? 10 : 15,
          color: palette.onAccent,
        ),
      );
    }

    final previewTitle = hasDino
        ? 'Dino Tasks'
        : hasCat
            ? 'Meow Tasks'
            : isMochi
                ? 'My Day ♡'
                : hasFlower
                    ? 'Bloom Tasks ✿'
                    : isAurora
                        ? 'Starlight ✦'
                        : isRetro
                            ? 'TAPE 01'
                            : 'My Tasks';

    final firstTaskTitle = hasDino
        ? 'Party time'
        : hasCat
            ? 'Feed kitty'
            : isMochi
                ? 'Drink water'
                : hasFlower
                    ? 'Water plants'
                    : isAurora
                        ? 'Stargaze'
                        : isRetro
                            ? 'Rewind tape'
                            : 'Ship theme picker';

    final secondTaskTitle = hasDino
        ? 'Dino stomp'
        : hasCat
            ? 'Cuddle nap'
            : isMochi
                ? 'Stretch break'
                : hasFlower
                    ? 'Morning bloom'
                    : isAurora
                        ? 'Night journal'
                        : isRetro
                            ? 'Mix playlist'
                            : 'Review widget';

    final contentColumn = Column(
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
              Expanded(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        previewTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: shape.headingFontFamily,
                          fontSize: compact ? 9.5 : 16,
                          fontWeight: shape.preset == AppThemePreset.brutalist ||
                                  isPixel
                              ? FontWeight.w800
                              : FontWeight.w700,
                          letterSpacing: -0.3,
                          color: palette.textPrimary,
                        ),
                      ),
                    ),
                    if (showsDino && !compact) ...[
                      const SizedBox(width: 6),
                      const DinoPeekingArt(
                        width: 24,
                        showHands: false,
                        expression: DinoExpression.happy,
                      ),
                    ],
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
                    if (hasFlower && !compact) ...[
                      const SizedBox(width: 6),
                      BloomFlowerArt(
                        size: 20,
                        petalColor: palette.surface,
                        accentColor: palette.accent,
                        outlineColor: palette.hairline,
                        centerColor: palette.onAccent,
                        showLeaf: false,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              addButton(),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 12),
          child: Column(
            children: [
              taskRow(firstTaskTitle, false),
              SizedBox(height: compact ? 4 : 7),
              taskRow(secondTaskTitle, true),
            ],
          ),
        ),
        SizedBox(
          height: showsDino
              ? (compact ? 16 : 28)
              : hasCat
                  ? (compact ? 14 : 24)
                  : hasFlower
                      ? (compact ? 10 : 18)
                      : (compact ? 6 : 12),
        ),
        miniNavBar(),
      ],
    );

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
      child: isFrosted
          ? Stack(
              children: [
                Positioned(
                  left: compact ? -14 : -24,
                  top: compact ? -14 : -24,
                  child: Container(
                    width: compact ? 52 : 100,
                    height: compact ? 52 : 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.accent.withValues(
                        alpha: palette.isDark ? 0.28 : 0.22,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: compact ? -10 : -16,
                  bottom: compact ? -10 : -18,
                  child: Container(
                    width: compact ? 48 : 96,
                    height: compact ? 48 : 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.accent.withValues(
                        alpha: palette.isDark ? 0.20 : 0.16,
                      ),
                    ),
                  ),
                ),
                contentColumn,
              ],
            )
          : contentColumn,
    );
  }
}
