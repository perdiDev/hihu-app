import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/app_theme_preset.dart';
import 'package:hihuu/providers/focus_controller.dart';
import 'package:hihuu/providers/tasks_controller.dart';
import 'package:hihuu/theme/app_theme.dart';
import 'package:hihuu/widgets/dashboard/misa_roam_bar.dart';
import 'package:hihuu/widgets/misa_mascot.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrapRoamBar({
  required DateTime selectedDate,
  bool showDefaultMascot = true,
  bool disableAnimations = false,
  FocusController? focusController,
  math.Random? random,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<TasksController>(create: (_) => TasksController()),
      ChangeNotifierProvider<FocusController>(
        create: (_) => focusController ?? FocusController(),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.fromConfig(
        AppThemeConfig(
          preset: AppThemePreset.dino,
          showDefaultMascot: showDefaultMascot,
        ),
        brightness: Brightness.light,
      ),
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(400, 800),
          disableAnimations: disableAnimations,
        ),
        child: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: MisaRoamBar(
              selectedDate: selectedDate,
              random: random,
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('hides MisaRoamBar when showDefaultMascot is false', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapRoamBar(
        selectedDate: DateTime(2027, 1, 1),
        showDefaultMascot: false,
      ),
    );
    await tester.pump();
    expect(find.byType(MisaMascot), findsNothing);
  });

  testWidgets('stays stationary when disableAnimations is true', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapRoamBar(
        selectedDate: DateTime(2027, 1, 1),
        disableAnimations: true,
        random: math.Random(42),
      ),
    );
    final initialDx = tester.getCenter(find.byType(MisaMascot)).dx;

    await tester.pump(const Duration(seconds: 6));
    final laterDx = tester.getCenter(find.byType(MisaMascot)).dx;

    expect(laterDx, equals(initialDx));
    final mascot = tester.widget<MisaMascot>(find.byType(MisaMascot));
    expect(mascot.animation, MisaAnimation.none);
  });

  testWidgets('walks horizontally and stays within bar bounds on date change', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapRoamBar(
        selectedDate: DateTime(2027, 1, 4), // Monday
        random: math.Random(7),
      ),
    );
    await tester.pump();
    final initialDx = tester.getCenter(find.byType(MisaMascot)).dx;

    // Switch to Sunday -> Misa walks toward the right side of the lane.
    await tester.pumpWidget(
      _wrapRoamBar(
        selectedDate: DateTime(2027, 1, 10), // Sunday
        random: math.Random(7),
      ),
    );
    await tester.pump(const Duration(milliseconds: 900));

    final midMascot = tester.widget<MisaMascot>(find.byType(MisaMascot));
    expect(midMascot.animation, MisaAnimation.walk);

    await tester.pump(const Duration(milliseconds: 3200));
    final barRect = tester.getRect(find.byType(MisaRoamBar));
    final finalDx = tester.getCenter(find.byType(MisaMascot)).dx;
    expect(finalDx, greaterThan(initialDx));
    expect(finalDx, inInclusiveRange(barRect.left, barRect.right));
  });

  testWidgets('tapping Misa triggers playful jump reaction', (tester) async {
    await tester.pumpWidget(
      _wrapRoamBar(
        selectedDate: DateTime(2027, 1, 1),
        random: math.Random(1),
      ),
    );
    await tester.pump();

    await tester.tap(find.byType(MisaMascot));
    await tester.pump();

    final mascot = tester.widget<MisaMascot>(find.byType(MisaMascot));
    expect(mascot.expression, MisaExpression.playful);
    expect(mascot.pose, MisaPose.cheering);
    expect(mascot.animation, MisaAnimation.jump);
  });
}
