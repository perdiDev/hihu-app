import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/app_theme_preset.dart';
import 'package:hihuu/theme/app_theme.dart';
import 'package:hihuu/widgets/calendar/calendar_components.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      theme: AppTheme.fromConfig(
        const AppThemeConfig(preset: AppThemePreset.minimal),
        brightness: Brightness.light,
      ),
      home: Scaffold(body: Center(child: child)),
    );
  }

  testWidgets('CalendarMonthGrid interpolates height smoothly when collapsing',
      (tester) async {
    final month = DateTime(2027, 1); // Jan 2027: starts Friday, 5 rows
    final selected = DateTime(2027, 1, 15); // Row 2 (0-indexed)
    final rowCount = CalendarMonthGrid.rowCountForMonth(month);
    expect(rowCount, 5);

    double heightOf() => tester.getSize(find.byType(CalendarMonthGrid)).height;

    await tester.pumpWidget(
      wrap(
        CalendarMonthGrid(
          focusedMonth: month,
          selectedDate: selected,
          eventsForDay: (_) => const [],
          hasTaskDue: (_) => false,
          onSelectDate: (_) {},
          collapseProgress: 0.0,
        ),
      ),
    );
    expect(heightOf(), closeTo(rowCount * CalendarMonthGrid.rowHeight, 0.01));

    await tester.pumpWidget(
      wrap(
        CalendarMonthGrid(
          focusedMonth: month,
          selectedDate: selected,
          eventsForDay: (_) => const [],
          hasTaskDue: (_) => false,
          onSelectDate: (_) {},
          collapseProgress: 0.5,
        ),
      ),
    );
    final midExpected =
        ((rowCount + 1) / 2.0) * CalendarMonthGrid.rowHeight;
    expect(heightOf(), closeTo(midExpected, 0.01));

    await tester.pumpWidget(
      wrap(
        CalendarMonthGrid(
          focusedMonth: month,
          selectedDate: selected,
          eventsForDay: (_) => const [],
          hasTaskDue: (_) => false,
          onSelectDate: (_) {},
          collapseProgress: 1.0,
        ),
      ),
    );
    expect(heightOf(), closeTo(CalendarMonthGrid.rowHeight, 0.01));
    // Selected day remains visible and tappable in collapsed week mode.
    expect(find.text('15'), findsOneWidget);
  });
}
