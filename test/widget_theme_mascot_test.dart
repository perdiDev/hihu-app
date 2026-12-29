import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/app_theme_preset.dart';
import 'package:hihuu/models/widget_config.dart';
import 'package:hihuu/widgets/dino_character_art.dart';
import 'package:hihuu/widgets/widget_theme_mascot.dart';

void main() {
  group('Widget theme mascots', () {
    test('enables mascots by default only for dino, neko, mochi, bloom, and petal', () {
      const enabled = {
        AppThemePreset.dino,
        AppThemePreset.neko,
        AppThemePreset.mochi,
        AppThemePreset.bloom,
        AppThemePreset.petal,
      };
      for (final preset in AppThemePreset.values) {
        expect(
          themeHasWidgetMascot(preset),
          enabled.contains(preset),
          reason: 'Unexpected mascot flag for preset ${preset.id}',
        );
      }
    });

    test('resolves default Dino mascot on non-character themes when enabled', () {
      expect(
        resolveWidgetMascotPreset(AppThemePreset.minimal, showDefaultMascot: false),
        isNull,
      );
      expect(
        resolveWidgetMascotPreset(AppThemePreset.minimal, showDefaultMascot: true),
        AppThemePreset.dino,
      );
      expect(
        resolveWidgetMascotPreset(AppThemePreset.aurora, showDefaultMascot: true),
        AppThemePreset.dino,
      );
      expect(
        resolveWidgetMascotPreset(AppThemePreset.neko, showDefaultMascot: true),
        AppThemePreset.neko,
      );
      expect(
        resolveWidgetMascotPreset(AppThemePreset.dino, showDefaultMascot: false),
        AppThemePreset.dino,
      );
    });

    test('uses varied expressions and non-monotonous placements across widgets', () {
      final expressions = <WidgetMascotExpression>{};
      final placements = <String>{};

      for (final kind in WidgetKind.values) {
        final p = WidgetMascotPlacement.forKind(kind);
        expressions.add(p.expression);
        placements.add(
          '${p.alignment}|${p.offset.dx},${p.offset.dy}|${p.angleDeg}',
        );
      }

      expect(expressions.length, WidgetKind.values.length);
      expect(placements.length, WidgetKind.values.length);
    });

    testWidgets('renders DinoCharacterArt, DinoPeekingArt, and DinoFootprintCheck cleanly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                DinoCharacterArt(size: 64, expression: DinoExpression.happy, showFlair: true),
                DinoCharacterArt(size: 64, expression: DinoExpression.playful),
                DinoCharacterArt(size: 64, expression: DinoExpression.wink),
                DinoPeekingArt(width: 52, showHands: true),
                DinoFootprintCheck(
                  checked: true,
                  ringColor: Color(0xFF4CAF1F),
                  fillColor: Color(0xFF4CAF1F),
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.byType(DinoCharacterArt), findsNWidgets(3));
      expect(find.byType(DinoPeekingArt), findsOneWidget);
      expect(find.byType(DinoFootprintCheck), findsOneWidget);
    });
  });
}
