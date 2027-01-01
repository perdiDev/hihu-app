import 'package:googleapis/tasks/v1.dart' as gtasks;

class TaskListModel {
  const TaskListModel({
    required this.id,
    required this.title,
    this.updated,
    this.isArchived = false,
    this.icon,
  });

  final String id;
  final String title;
  final DateTime? updated;
  final bool isArchived;
  final String? icon;

  TaskListModel copyWith({
    String? id,
    String? title,
    DateTime? updated,
    bool? isArchived,
    String? icon,
    bool clearIcon = false,
  }) {
    return TaskListModel(
      id: id ?? this.id,
      title: title ?? this.title,
      updated: updated ?? this.updated,
      isArchived: isArchived ?? this.isArchived,
      icon: clearIcon ? null : (icon ?? this.icon),
    );
  }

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
        'isArchived': isArchived,
        'icon': icon,
      };

  factory TaskListModel.fromJson(Map<String, dynamic> json) {
    return TaskListModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled List',
      updated: json['updated'] != null
          ? DateTime.tryParse(json['updated'] as String)
          : null,
      isArchived: json['isArchived'] as bool? ?? false,
      icon: json['icon'] as String?,
    );
  }
}
