import 'package:googleapis/tasks/v1.dart' as gtasks;

class TaskListModel {
  const TaskListModel({
    required this.id,
    required this.title,
    this.updated,
  });

  final String id;
  final String title;
  final DateTime? updated;

  factory TaskListModel.fromGoogle(gtasks.TaskList list) {
    return TaskListModel(
      id: list.id ?? '',
      title: list.title ?? 'Untitled List',
      updated: list.updated != null ? DateTime.tryParse(list.updated!) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'updated': updated?.toIso8601String(),
      };

  factory TaskListModel.fromJson(Map<String, dynamic> json) {
    return TaskListModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled List',
      updated: json['updated'] != null
          ? DateTime.tryParse(json['updated'] as String)
          : null,
    );
  }
}
