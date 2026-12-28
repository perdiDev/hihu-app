import 'package:material_ui/material_ui.dart';

/// Priority levels stored inside Google Tasks `notes` as a lightweight tag
/// (`[P1]`, `[P2]`, `[P3]`) because the Google Tasks API v1 does not have a
/// native priority field. This keeps priority synced across all devices.
enum TaskPriority {
  none,
  low,
  medium,
  high;

  String get label {
    switch (this) {
      case TaskPriority.high:
        return 'High';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.low:
        return 'Low';
      case TaskPriority.none:
        return 'None';
    }
  }

  String get tag {
    switch (this) {
      case TaskPriority.high:
        return '[P1]';
      case TaskPriority.medium:
        return '[P2]';
      case TaskPriority.low:
        return '[P3]';
      case TaskPriority.none:
        return '';
    }
  }

  Color get color {
    switch (this) {
      case TaskPriority.high:
        return const Color(0xFFEF4444);
      case TaskPriority.medium:
        return const Color(0xFFF59E0B);
      case TaskPriority.low:
        return const Color(0xFF10B981);
      case TaskPriority.none:
        return const Color(0xFF94A3B8);
    }
  }

  int get sortWeight {
    switch (this) {
      case TaskPriority.high:
        return 0;
      case TaskPriority.medium:
        return 1;
      case TaskPriority.low:
        return 2;
      case TaskPriority.none:
        return 3;
    }
  }

  static final RegExp _tagPattern = RegExp(r'^\[(P[1-3])\]\s*');

  /// Extracts priority and cleaned notes from the raw Google Tasks notes string.
  static ({TaskPriority priority, String cleanNotes}) parseNotes(String? raw) {
    if (raw == null || raw.isEmpty) {
      return (priority: TaskPriority.none, cleanNotes: '');
    }
    final match = _tagPattern.firstMatch(raw);
    if (match == null) {
      return (priority: TaskPriority.none, cleanNotes: raw);
    }
    final code = match.group(1);
    final priority = switch (code) {
      'P1' => TaskPriority.high,
      'P2' => TaskPriority.medium,
      'P3' => TaskPriority.low,
      _ => TaskPriority.none,
    };
    return (
      priority: priority,
      cleanNotes: raw.substring(match.end).trimLeft(),
    );
  }

  /// Combines priority tag and plain user notes into the Google Tasks `notes` field.
  static String? composeNotes(TaskPriority priority, String? cleanNotes) {
    final trimmed = (cleanNotes ?? '').trim();
    if (priority == TaskPriority.none) {
      return trimmed.isEmpty ? null : trimmed;
    }
    return trimmed.isEmpty ? priority.tag : '${priority.tag} $trimmed';
  }
}
