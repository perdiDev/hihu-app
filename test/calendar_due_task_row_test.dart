import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/l10n/app_localizations.dart';
import 'package:hihuu/models/app_theme_preset.dart';
import 'package:hihuu/models/task_item_model.dart';
import 'package:hihuu/theme/app_theme.dart';
import 'package:hihuu/widgets/calendar/calendar_components.dart';
import 'package:hihuu/widgets/themed_checkmark.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrapRow(Widget child) {
  return MaterialApp(
    theme: AppTheme.fromConfig(
      const AppThemeConfig(preset: AppThemePreset.minimal),
      brightness: Brightness.light,
    ),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('id'),
    home: Scaffold(
      body: Center(
        child: SizedBox(width: 360, child: child),
      ),
    ),
  );
}

TaskItemModel _task({
  String id = 't1',
  String title = 'Kumpul tugas Pancasila',
  String? dueTime = '10:00',
}) {
  return TaskItemModel(
    id: id,
    title: title,
    taskListId: 'list-1',
    due: DateTime(2026, 12, 29),
    dueTime: dueTime,
  );
}

void main() {
  testWidgets('tapping checkbox toggles without triggering edit',
      (tester) async {
    var toggled = 0;
    var edited = 0;

    await tester.pumpWidget(
      _wrapRow(
        CalendarDueTaskRow(
          task: _task(),
          completedOnDay: false,
          showOverdueBadge: false,
          onToggle: () => toggled++,
          onEdit: () => edited++,
          onDelete: () {},
        ),
      ),
    );

    await tester.tap(find.byType(ThemedCheckmark));
    await tester.pump();

    expect(toggled, 1);
    expect(edited, 0);
  });

  testWidgets('tapping task title opens edit without toggling', (tester) async {
    var toggled = 0;
    var edited = 0;

    await tester.pumpWidget(
      _wrapRow(
        CalendarDueTaskRow(
          task: _task(),
          completedOnDay: false,
          showOverdueBadge: false,
          onToggle: () => toggled++,
          onEdit: () => edited++,
          onDelete: () {},
        ),
      ),
    );

    await tester.tap(find.text('Kumpul tugas Pancasila'));
    await tester.pump();

    expect(edited, 1);
    expect(toggled, 0);
  });

  testWidgets('swiping left triggers delete', (tester) async {
    var deleted = 0;

    await tester.pumpWidget(
      _wrapRow(
        CalendarDueTaskRow(
          task: _task(),
          completedOnDay: false,
          showOverdueBadge: false,
          onToggle: () {},
          onEdit: () {},
          onDelete: () => deleted++,
        ),
      ),
    );

    await tester.drag(find.byType(Dismissible), const Offset(-400, 0));
    await tester.pumpAndSettle();

    expect(deleted, 1);
  });

  testWidgets('swiping right toggles and does not delete', (tester) async {
    var toggled = 0;
    var deleted = 0;

    await tester.pumpWidget(
      _wrapRow(
        CalendarDueTaskRow(
          task: _task(),
          completedOnDay: false,
          showOverdueBadge: false,
          onToggle: () => toggled++,
          onEdit: () {},
          onDelete: () => deleted++,
        ),
      ),
    );

    await tester.drag(find.byType(Dismissible), const Offset(400, 0));
    await tester.pumpAndSettle();

    expect(toggled, 1);
    expect(deleted, 0);
  });

  testWidgets('confirmDelete returning false cancels swipe delete',
      (tester) async {
    var confirmed = 0;
    var deleted = 0;

    await tester.pumpWidget(
      _wrapRow(
        CalendarDueTaskRow(
          task: _task(),
          completedOnDay: false,
          showOverdueBadge: false,
          onToggle: () {},
          onEdit: () {},
          confirmDelete: () async {
            confirmed++;
            return false;
          },
          onDelete: () => deleted++,
        ),
      ),
    );

    await tester.drag(find.byType(Dismissible), const Offset(-400, 0));
    await tester.pumpAndSettle();

    expect(confirmed, 1);
    expect(deleted, 0);
  });
}
