import 'package:flutter_test/flutter_test.dart';
import 'package:gtask_widget/models/app_theme_preset.dart';
import 'package:gtask_widget/models/widget_config.dart';
import 'package:gtask_widget/widgets/widget_theme_mascot.dart';

void main() {
  group('Widget theme mascots', () {
    test('enables mascots only for neko, mochi, bloom, and petal', () {
      const enabled = {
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
  });
}
