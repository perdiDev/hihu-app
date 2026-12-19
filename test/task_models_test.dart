import 'package:flutter_test/flutter_test.dart';
import 'package:gtask_widget/models/task_item_model.dart';
import 'package:gtask_widget/models/task_priority.dart';
import 'package:gtask_widget/services/google_tasks_service.dart';

void main() {
  group('TaskPriority notes encoding', () {
    test('parses priority prefix and keeps user notes clean', () {
      final parsed = TaskPriority.parseNotes('[P1] Prepare slides');
      expect(parsed.priority, TaskPriority.high);
      expect(parsed.cleanNotes, 'Prepare slides');
    });

    test('returns none when no prefix is present', () {
      final parsed = TaskPriority.parseNotes('Regular note');
      expect(parsed.priority, TaskPriority.none);
      expect(parsed.cleanNotes, 'Regular note');
    });

    test('composes prefix with notes and omits empty notes', () {
      expect(TaskPriority.composeNotes(TaskPriority.medium, 'Check API'), '[P2] Check API');
      expect(TaskPriority.composeNotes(TaskPriority.low, ''), '[P3]');
      expect(TaskPriority.composeNotes(TaskPriority.none, '   '), isNull);
    });
  });

  group('GoogleTasksService.buildHierarchy', () {
    test('groups subtasks under parent and sorts roots by priority', () {
      final tasks = [
        const TaskItemModel(
          id: 't1',
          taskListId: 'list1',
          title: 'Low task',
          priority: TaskPriority.low,
        ),
        const TaskItemModel(
          id: 't2',
          taskListId: 'list1',
          title: 'High task',
          priority: TaskPriority.high,
        ),
        const TaskItemModel(
          id: 'sub1',
          taskListId: 'list1',
          title: 'Subtask A',
          parent: 't2',
        ),
      ];

      final tree = GoogleTasksService.buildHierarchy(tasks);
      expect(tree.length, 2);
      expect(tree.first.id, 't2');
      expect(tree.first.subtasks.length, 1);
      expect(tree.first.subtasks.first.id, 'sub1');
    });
  });
}
