import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hihuu/l10n/app_localizations.dart';
import 'package:hihuu/screens/onboarding_screen.dart';
import 'package:hihuu/theme/app_theme.dart';
import 'package:hihuu/widgets/misa_mascot.dart';

void main() {
  group('MisaMascot', () {
    test('resolveAnimation maps auto to concrete animation for every expression', () {
      for (final expression in MisaExpression.values) {
        final resolved = MisaMascot.resolveAnimation(
          expression,
          MisaAnimation.auto,
        );
        expect(resolved, isNot(MisaAnimation.auto));
      }
      expect(
        MisaMascot.resolveAnimation(MisaExpression.happy, MisaAnimation.jump),
        MisaAnimation.jump,
      );
    });

    testWidgets('renders every MisaExpression without errors', (tester) async {
      for (final expression in MisaExpression.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: MisaMascot(
                  size: 180,
                  expression: expression,
                  animation: MisaAnimation.auto,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 800));
        expect(find.byType(MisaMascot), findsOneWidget);
      }
    });

    testWidgets('renders every MisaAnimation preset without errors', (
      tester,
    ) async {
      for (final animation in MisaAnimation.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: MisaMascot(
                  size: 160,
                  expression: MisaExpression.happy,
                  animation: animation,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(MisaMascot), findsOneWidget);
      }
    });

    testWidgets('renders every MisaPose combined with expressions without errors', (
      tester,
    ) async {
      final expressions = MisaExpression.values;
      for (var i = 0; i < MisaPose.values.length; i++) {
        final pose = MisaPose.values[i];
        final expression = expressions[i % expressions.length];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: MisaMascot(
                  size: 176,
                  pose: pose,
                  expression: expression,
                  animation: MisaAnimation.auto,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(MisaMascot), findsOneWidget);
      }
    });

    testWidgets('supports static mode, hidden hat/effects, and onTap', (
      tester,
    ) async {
      var tapped = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: MisaMascot(
                size: 140,
                expression: MisaExpression.thinking,
                animate: false,
                showHat: false,
                showEffects: false,
                onTap: () => tapped++,
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(MisaMascot));
      await tester.pump();
      expect(tapped, 1);
    });

    testWidgets('OnboardingScreen shows language picker then interactive MisaMascot', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          theme: AppTheme.light(const Color(0xFF10B981)),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const OnboardingScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Bahasa Indonesia'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);

      await tester.tap(find.text('Lanjut'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final initialMascot = tester.widget<MisaMascot>(find.byType(MisaMascot));
      expect(initialMascot.expression, MisaExpression.happy);

      await tester.tap(find.byType(MisaMascot));
      await tester.pump(const Duration(milliseconds: 100));

      final updatedMascot = tester.widget<MisaMascot>(find.byType(MisaMascot));
      expect(updatedMascot.expression, MisaExpression.celebrating);
    });
  });
}
