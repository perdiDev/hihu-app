import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';

/// Progress status for a task.
///
/// Google Tasks API v1 natively supports only `needsAction` and `completed`, so
/// intermediate states (`inProgress`, `blocked`) are persisted as lightweight
/// metadata tags (`[Status:doing]`, `[Status:blocked]`) inside Google Tasks
/// `notes`. `todo` and `done` emit no tag so existing Google Tasks stay clean.
enum TaskStatus {
  todo,
  inProgress,
  blocked,
  done;

  /// English fallback label. Prefer [localizedLabel] in UI widgets.
  String get label {
    switch (this) {
      case TaskStatus.todo:
        return 'To Do';
      case TaskStatus.inProgress:
        return 'In Progress';
      case TaskStatus.blocked:
        return 'Blocked';
      case TaskStatus.done:
        return 'Done';
    }
  }

  String localizedLabel(AppLocalizations l10n) {
    switch (this) {
      case TaskStatus.todo:
        return l10n.taskStatusTodo;
      case TaskStatus.inProgress:
        return l10n.taskStatusInProgress;
      case TaskStatus.blocked:
        return l10n.taskStatusBlocked;
      case TaskStatus.done:
        return l10n.taskStatusDone;
    }
  }

  /// Lightweight metadata tag persisted inside Google Tasks `notes`.
  ///
  /// Returns an empty string for [todo] (default `needsAction`) and [done]
  /// (native `completed`).
  String get tag {
    switch (this) {
      case TaskStatus.inProgress:
        return '[Status:doing]';
      case TaskStatus.blocked:
        return '[Status:blocked]';
      case TaskStatus.todo:
      case TaskStatus.done:
        return '';
    }
  }

  Color get color {
    switch (this) {
      case TaskStatus.todo:
        return const Color(0xFF64748B);
      case TaskStatus.inProgress:
        return const Color(0xFF3B82F6);
      case TaskStatus.blocked:
        return const Color(0xFFF59E0B);
      case TaskStatus.done:
        return const Color(0xFF10B981);
    }
  }

  IconData get icon {
    switch (this) {
      case TaskStatus.todo:
        return LucideIcons.circle;
      case TaskStatus.inProgress:
        return LucideIcons.timer;
      case TaskStatus.blocked:
        return LucideIcons.circlePause;
      case TaskStatus.done:
        return LucideIcons.circleCheck;
    }
  }

  int get sortWeight {
    switch (this) {
      case TaskStatus.inProgress:
        return 0;
      case TaskStatus.todo:
        return 1;
      case TaskStatus.blocked:
        return 2;
      case TaskStatus.done:
        return 3;
    }
  }

  /// Next logical status when cycling via quick tap.
  TaskStatus get nextQuickStatus {
    switch (this) {
      case TaskStatus.todo:
        return TaskStatus.inProgress;
      case TaskStatus.inProgress:
        return TaskStatus.done;
      case TaskStatus.blocked:
        return TaskStatus.inProgress;
      case TaskStatus.done:
        return TaskStatus.todo;
    }
  }

  static final RegExp _tagPattern = RegExp(
    r'^\[Status:([a-zA-Z0-9_-]+)\]\s*',
    caseSensitive: false,
  );

  /// Extracts status tag (`[Status:doing]`, `[Status:blocked]`, etc.) and
  /// cleaned notes from the start of a raw Google Tasks `notes` string.
  static ({TaskStatus? status, String cleanNotes}) parseNotes(String? raw) {
    if (raw == null || raw.isEmpty) {
      return (status: null, cleanNotes: '');
    }
    final match = _tagPattern.firstMatch(raw);
    if (match == null) {
      return (status: null, cleanNotes: raw);
    }
    final parsed = tryParseTagValue(match.group(1));
    return (
      status: parsed,
      cleanNotes: raw.substring(match.end).trimLeft(),
    );
  }

  static TaskStatus? tryParseTagValue(String? raw) {
    if (raw == null) return null;
    switch (raw.trim().toLowerCase()) {
      case 'doing':
      case 'in_progress':
      case 'in-progress':
      case 'inprogress':
      case 'wip':
      case 'progress':
        return TaskStatus.inProgress;
      case 'blocked':
      case 'waiting':
      case 'hold':
      case 'on_hold':
      case 'on-hold':
        return TaskStatus.blocked;
      case 'todo':
      case 'to_do':
      case 'to-do':
        return TaskStatus.todo;
      case 'done':
      case 'completed':
        return TaskStatus.done;
      default:
        return null;
    }
  }

  static TaskStatus fromStorageName(
    String? name, {
    required bool isCompleted,
  }) {
    if (isCompleted) return TaskStatus.done;
    if (name == null || name.isEmpty) return TaskStatus.todo;
    for (final value in TaskStatus.values) {
      if (value.name == name) {
        return value == TaskStatus.done ? TaskStatus.todo : value;
      }
    }
    return TaskStatus.todo;
  }
}
