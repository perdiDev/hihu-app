import 'package:flutter_test/flutter_test.dart';
import 'package:googleapis/tasks/v1.dart' as gtasks;
import 'package:hihuu/l10n/app_localizations.dart';
import 'package:hihuu/models/task_item_model.dart';
import 'package:hihuu/models/task_priority.dart';
import 'package:hihuu/models/task_status.dart';
import 'package:hihuu/services/offline_sync_queue.dart';
import 'package:hihuu/theme/app_theme.dart';
import 'package:hihuu/utils/smart_quick_add_parser.dart';
import 'package:hihuu/widgets/task_kanban_board.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('TaskStatus tag parsing & composing', () {
    test('parses and composes status tags cleanly with other metadata', () {
      final notes = TaskItemModel.composeTaskNotes(
        TaskPriority.high,
        '14:30',
        'Finish API integration',
        status: TaskStatus.inProgress,
        isStarred: true,
      );

      expect(notes, contains('[P1]'));
      expect(notes, contains('[Status:doing]'));
      expect(notes, contains('[S]'));
      expect(notes, contains('[Time:14.30]'));
      expect(notes, contains('Finish API integration'));

      final parsed = TaskItemModel.parseTaskNotes(notes);
      expect(parsed.priority, TaskPriority.high);
      expect(parsed.status, TaskStatus.inProgress);
      expect(parsed.isStarred, isTrue);
      expect(parsed.dueTime, '14:30');
      expect(parsed.cleanNotes, 'Finish API integration');
    });

    test('emits no status tag for todo or done', () {
      final todoNotes = TaskItemModel.composeTaskNotes(
        TaskPriority.none,
        null,
        'Plain task',
        status: TaskStatus.todo,
      );
      expect(todoNotes, 'Plain task');

      final doneNotes = TaskItemModel.composeTaskNotes(
        TaskPriority.none,
        null,
        'Completed task',
        status: TaskStatus.done,
      );
      expect(doneNotes, 'Completed task');
    });

    test('Google Tasks round-trip preserves blocked and inProgress status', () {
      const model = TaskItemModel(
        id: 't1',
        taskListId: 'l1',
        title: 'Wait for design review',
        notes: 'Ping Sarah',
        priority: TaskPriority.medium,
        status: TaskStatus.blocked,
      );

      final gTask = model.toGoogleTask();
      expect(gTask.status, 'needsAction');
      expect(gTask.notes, contains('[Status:blocked]'));

      final restored = TaskItemModel.fromGoogle(gTask, taskListId: 'l1');
      expect(restored.status, TaskStatus.blocked);
      expect(restored.isCompleted, isFalse);
      expect(restored.priority, TaskPriority.medium);
      expect(restored.notes, 'Ping Sarah');
    });

    test('keeps isCompleted and status synchronized in constructor & copyWith',
        () {
      const completed = TaskItemModel(
        id: 't1',
        taskListId: 'l1',
        title: 'Done task',
        isCompleted: true,
        status: TaskStatus.inProgress,
      );
      expect(completed.status, TaskStatus.done);
      expect(completed.effectiveStatus, TaskStatus.done);

      final reopened = completed.copyWith(status: TaskStatus.inProgress);
      expect(reopened.isCompleted, isFalse);
      expect(reopened.status, TaskStatus.inProgress);

      final finished = reopened.copyWith(status: TaskStatus.done);
      expect(finished.isCompleted, isTrue);
      expect(finished.status, TaskStatus.done);

      final gDone = gtasks.Task(
        id: 't2',
        title: 'Completed externally',
        status: 'completed',
        notes: '[Status:doing] Old note',
      );
      final fromG = TaskItemModel.fromGoogle(gDone, taskListId: 'l1');
      expect(fromG.isCompleted, isTrue);
      expect(fromG.status, TaskStatus.done);
      expect(fromG.notes, 'Old note');
    });
  });

  group('OfflineSyncQueue & SmartQuickAddParser status support', () {
    test('serializes and deserializes task status', () {
      const task = TaskItemModel(
        id: 'local_1',
        taskListId: 'l1',
        title: 'Offline doing',
        status: TaskStatus.inProgress,
      );

      final map = OfflineSyncQueue.serializeTask(task);
      expect(map['status'], 'inProgress');

      final restored = OfflineSyncQueue.deserializeTask(map);
      expect(restored.status, TaskStatus.inProgress);
      expect(restored.isCompleted, isFalse);
    });

    test('parses !doing and !blocked tokens in SmartQuickAddParser', () {
      final doing = SmartQuickAddParser.parse('Build kanban !doing !p1');
      expect(doing.title, 'Build kanban');
      expect(doing.status, TaskStatus.inProgress);
      expect(doing.priority, TaskPriority.high);

      final blocked = SmartQuickAddParser.parse('Deploy release !blocked');
      expect(blocked.title, 'Deploy release');
      expect(blocked.status, TaskStatus.blocked);
    });
  });

  group('TaskKanbanBoard widget', () {
    testWidgets('renders all 4 status columns and tasks', (tester) async {
      TaskStatus? addedStatus;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(const Color(0xFF4F46E5)),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: TaskKanbanBoard(
              todoTasks: const [
                TaskItemModel(
                  id: '1',
                  taskListId: 'l1',
                  title: 'Plan roadmap',
                ),
              ],
              inProgressTasks: const [
                TaskItemModel(
                  id: '2',
                  taskListId: 'l1',
                  title: 'Write tests',
                  status: TaskStatus.inProgress,
                ),
              ],
              blockedTasks: const [],
              doneTasks: const [
                TaskItemModel(
                  id: '3',
                  taskListId: 'l1',
                  title: 'Setup repo',
                  isCompleted: true,
                ),
              ],
              onChangeStatus: (_, __) {},
              onToggleTask: (_) {},
              onEditTask: (_) {},
              onAddTaskWithStatus: (s) => addedStatus = s,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('To Do'), findsOneWidget);
      expect(find.text('Plan roadmap'), findsOneWidget);
      expect(find.text('In Progress'), findsOneWidget);
      expect(find.text('Write tests'), findsOneWidget);

      await tester.tap(find.byTooltip('Add task in To Do'));
      await tester.pump();
      expect(addedStatus, TaskStatus.todo);
    });
  });
}
