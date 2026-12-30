import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/l10n/app_localizations.dart';
import 'package:hihuu/models/app_theme_preset.dart';
import 'package:hihuu/models/task_item_model.dart';
import 'package:hihuu/models/task_list_model.dart';
import 'package:hihuu/models/task_priority.dart';
import 'package:hihuu/models/task_recurrence.dart';
import 'package:hihuu/theme/app_theme.dart';
import 'package:hihuu/widgets/recurring_delete_dialog.dart';
import 'package:hihuu/widgets/task_editor_sheet.dart';
import 'package:material_ui/material_ui.dart';

final _lists = [
  const TaskListModel(id: 'list-1', title: 'Kerja'),
  const TaskListModel(id: 'list-2', title: 'Pribadi'),
];

TaskItemModel _sampleTask({
  TaskRecurrence? recurrence,
}) {
  return TaskItemModel(
    id: 'task-1',
    taskListId: 'list-1',
    title: 'Presentasi kuartal 4 #kerja',
    notes: 'Siapkan slide ringkasan metrik dan demo produk.',
    priority: TaskPriority.high,
    due: DateTime(2026, 12, 31),
    dueTime: '14:00',
    isStarred: true,
    remindBeforeMinutes: 60,
    recurrence: recurrence,
    subtasks: const [
      TaskItemModel(
        id: 'sub-1',
        taskListId: 'list-1',
        title: 'Finalisasi deck',
        isCompleted: true,
      ),
      TaskItemModel(
        id: 'sub-2',
        taskListId: 'list-1',
        title: 'Latihan demo',
        isCompleted: false,
      ),
    ],
  );
}

Widget _buildHost({
  TaskItemModel? existingTask,
  required ValueChanged<TaskEditorResult?> onResult,
}) {
  return MaterialApp(
    theme: AppTheme.fromConfig(
      const AppThemeConfig(preset: AppThemePreset.minimal),
      brightness: Brightness.light,
    ),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('id'),
    home: Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: FilledButton(
            onPressed: () async {
              final res = await TaskEditorSheet.show(
                context,
                taskLists: _lists,
                initialListId: 'list-1',
                existingTask: existingTask,
              );
              onResult(res);
            },
            child: const Text('Buka'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('existing task opens in view mode with Ubah, Hapus, Tutup tabs',
      (tester) async {
    TaskEditorResult? captured;
    await tester.pumpWidget(
      _buildHost(
        existingTask: _sampleTask(),
        onResult: (r) => captured = r,
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    // View mode: no TextFields, clean task details & 3 action tabs visible
    expect(find.byKey(const ValueKey('task_view_mode')), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Presentasi kuartal 4 #kerja'), findsOneWidget);
    expect(
      find.text('Siapkan slide ringkasan metrik dan demo produk.'),
      findsOneWidget,
    );
    expect(find.text('Kerja'), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget);
    expect(find.text('Ubah'), findsOneWidget);
    expect(find.byKey(const ValueKey('task_view_tab_delete')), findsOneWidget);
    expect(find.byTooltip('Hapus'), findsOneWidget);
    expect(find.text('Tutup'), findsOneWidget);

    // Tapping Tutup closes the sheet with null
    await tester.tap(find.byKey(const ValueKey('task_view_tab_close')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('task_view_mode')), findsNothing);
    expect(captured, isNull);
  });

  testWidgets('new task opens directly in edit mode', (tester) async {
    await tester.pumpWidget(
      _buildHost(
        existingTask: null,
        onResult: (_) {},
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('task_edit_mode')), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('Tambah tugas'), findsOneWidget);
  });

  testWidgets('tapping Ubah switches to edit mode and back returns to view mode',
      (tester) async {
    await tester.pumpWidget(
      _buildHost(
        existingTask: _sampleTask(),
        onResult: (_) {},
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('task_view_tab_edit')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('task_edit_mode')), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('Simpan perubahan'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('task_edit_back_to_view')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('task_view_mode')), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('tapping Hapus confirms and returns deleted result',
      (tester) async {
    TaskEditorResult? captured;
    await tester.pumpWidget(
      _buildHost(
        existingTask: _sampleTask(),
        onResult: (r) => captured = r,
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('task_view_tab_delete')));
    await tester.pumpAndSettle();

    expect(find.text('Hapus tugas?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.isDeleted, isTrue);
  });

  testWidgets('tapping Hapus on recurring task prompts scope and returns it',
      (tester) async {
    TaskEditorResult? captured;
    await tester.pumpWidget(
      _buildHost(
        existingTask: _sampleTask(
          recurrence: const TaskRecurrence(
            frequency: RecurrenceFrequency.day,
            interval: 1,
          ),
        ),
        onResult: (r) => captured = r,
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('task_view_tab_delete')));
    await tester.pumpAndSettle();

    expect(find.text('Hapus tugas berulang'), findsOneWidget);
    await tester.tap(find.text('Hanya kejadian ini'));
    await tester.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.isDeleted, isTrue);
    expect(captured!.recurringDeleteScope, RecurringDeleteScope.thisOnly);
  });

  testWidgets('new task prefills title, notes, due, time, priority, and star',
      (tester) async {
    TaskEditorResult? captured;
    final due = DateTime(2026, 12, 30);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.fromConfig(
          const AppThemeConfig(preset: AppThemePreset.minimal),
          brightness: Brightness.light,
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                onPressed: () async {
                  captured = await TaskEditorSheet.show(
                    context,
                    taskLists: _lists,
                    initialListId: 'list-1',
                    initialTitle: 'Beli susu',
                    initialNotes: '#rumah',
                    initialPriority: TaskPriority.high,
                    initialDue: due,
                    initialDueTime: '14:30',
                    initialIsStarred: true,
                  );
                },
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    expect(find.text('Beli susu'), findsOneWidget);
    expect(find.text('#rumah'), findsOneWidget);
    expect(find.text('14:30'), findsOneWidget);

    final submitButton = find.text('Tambah tugas');
    await tester.ensureVisible(submitButton);
    await tester.pumpAndSettle();
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.title, 'Beli susu');
    expect(captured!.notes, '#rumah');
    expect(captured!.priority, TaskPriority.high);
    expect(captured!.due, due);
    expect(captured!.dueTime, '14:30');
    expect(captured!.isStarred, isTrue);
  });

  testWidgets(
      'title wraps up to 2 lines with next action and notes auto-grows up to 5 lines',
      (tester) async {
    await tester.pumpWidget(
      _buildHost(
        existingTask: null,
        onResult: (_) {},
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    final titleFinder = find.byKey(const ValueKey('task_editor_title_field'));
    final notesFinder = find.byKey(const ValueKey('task_editor_notes_field'));

    final titleField = tester.widget<TextField>(titleFinder);
    final notesField = tester.widget<TextField>(notesFinder);

    expect(titleField.minLines, 1);
    expect(titleField.maxLines, 2);
    expect(titleField.keyboardType, TextInputType.text);
    expect(titleField.textInputAction, TextInputAction.next);

    expect(notesField.minLines, 1);
    expect(notesField.maxLines, 5);
    expect(notesField.keyboardType, TextInputType.multiline);
    expect(notesField.textInputAction, TextInputAction.newline);

    await tester.enterText(titleFinder, 'Rapat sprint mingguan');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();

    expect(notesField.focusNode?.hasFocus, isTrue);
  });
}
