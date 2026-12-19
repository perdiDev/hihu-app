import 'package:flutter_test/flutter_test.dart';
import 'package:gtask_widget/models/widget_config.dart';

void main() {
  group('WidgetConfig Time Now font option', () {
    test('provides exactly 15 font options and defaults to sans', () {
      expect(TimeNowFont.values.length, 15);
      const cfg = WidgetConfig();
      expect(cfg.timeNowFont, TimeNowFont.sans);
      expect(cfg.timeNowFont.flutterFontFamily, isNull);
    });

    test('round-trips all 15 TimeNowFont values through JSON', () {
      for (final font in TimeNowFont.values) {
        final cfg = WidgetConfig(timeNowFont: font);
        final decoded = WidgetConfig.fromJson(cfg.toJson());
        expect(decoded.timeNowFont, font);
      }
    });

    test('falls back to sans for unknown font value', () {
      final decoded = WidgetConfig.fromJson({'timeNowFont': 'unknown_font'});
      expect(decoded.timeNowFont, TimeNowFont.sans);
    });

    test('copyWith updates timeNowFont cleanly', () {
      const cfg = WidgetConfig();
      final updated = cfg.copyWith(timeNowFont: TimeNowFont.serifMono);
      expect(updated.timeNowFont, TimeNowFont.serifMono);
      expect(updated.timeNowFont.flutterFontFamily, 'serif-monospace');
      expect(cfg.timeNowFont, TimeNowFont.sans);
    });
  });
}
