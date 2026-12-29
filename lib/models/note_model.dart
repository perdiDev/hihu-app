import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import '../utils/markdown_text_controller.dart';

/// Curated, calm background tints for note cards.
/// Kept subtle so they stay harmonious across both light and dark themes.
enum NoteColor {
  none('Default'),
  sand('Sand'),
  sage('Sage'),
  sky('Sky'),
  lavender('Lavender'),
  peach('Peach'),
  rose('Rose');

  const NoteColor(this.label);

  final String label;

  /// Returns a subtle card fill color for the given [isDark] mode,
  /// or `null` when using the theme's default surface.
  Color? surfaceTint({required bool isDark}) {
    switch (this) {
      case NoteColor.none:
        return null;
      case NoteColor.sand:
        return isDark ? const Color(0xFF2B261C) : const Color(0xFFFAF3E0);
      case NoteColor.sage:
        return isDark ? const Color(0xFF1E2922) : const Color(0xFFEAF4EC);
      case NoteColor.sky:
        return isDark ? const Color(0xFF1C2630) : const Color(0xFFEAF2FA);
      case NoteColor.lavender:
        return isDark ? const Color(0xFF252130) : const Color(0xFFF1EDFA);
      case NoteColor.peach:
        return isDark ? const Color(0xFF2E221D) : const Color(0xFFFCEEE6);
      case NoteColor.rose:
        return isDark ? const Color(0xFF2D2025) : const Color(0xFFFAECF0);
    }
  }

  /// Returns a crisp swatch color for the color picker dot.
  Color swatchColor({required bool isDark}) {
    switch (this) {
      case NoteColor.none:
        return isDark ? const Color(0xFF2B2E36) : const Color(0xFFFFFFFF);
      case NoteColor.sand:
        return isDark ? const Color(0xFF8C7346) : const Color(0xFFE6CE96);
      case NoteColor.sage:
        return isDark ? const Color(0xFF4C7C5E) : const Color(0xFF9AC9AA);
      case NoteColor.sky:
        return isDark ? const Color(0xFF4A7398) : const Color(0xFF9AC0E3);
      case NoteColor.lavender:
        return isDark ? const Color(0xFF6B5C99) : const Color(0xFFBFB1E6);
      case NoteColor.peach:
        return isDark ? const Color(0xFF946148) : const Color(0xFFE6B59C);
      case NoteColor.rose:
        return isDark ? const Color(0xFF915568) : const Color(0xFFE3A8B9);
    }
  }

  static NoteColor fromName(String? name) {
    if (name == null || name.isEmpty) return NoteColor.none;
    return NoteColor.values.firstWhere(
      (c) => c.name == name,
      orElse: () => NoteColor.none,
    );
  }
}

/// Sort options for the notes workspace.
enum NoteSortOrder {
  updatedDesc('Recently edited'),
  createdDesc('Newest created'),
  titleAsc('Title A–Z');

  const NoteSortOrder(this.label);

  final String label;
}

/// High-level filter tabs inside the notes workspace.
enum NoteViewFilter {
  all('All'),
  pinned('Pinned'),
  checklist('Checklists'),
  archived('Archive'),
  locked('Locked'),
  trashed('Trash');

  const NoteViewFilter(this.label);

  final String label;
}

/// A single checkable item attached to a [NoteModel].
@immutable
class NoteChecklistItem {
  const NoteChecklistItem({
    required this.id,
    required this.text,
    this.isDone = false,
  });

  final String id;
  final String text;
  final bool isDone;

  NoteChecklistItem copyWith({
    String? id,
    String? text,
    bool? isDone,
  }) {
    return NoteChecklistItem(
      id: id ?? this.id,
      text: text ?? this.text,
      isDone: isDone ?? this.isDone,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'text': text,
        'isDone': isDone,
      };

  factory NoteChecklistItem.fromJson(Map<String, Object?> json) {
    return NoteChecklistItem(
      id: json['id'] as String? ?? '',
      text: json['text'] as String? ?? '',
      isDone: json['isDone'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NoteChecklistItem &&
        other.id == id &&
        other.text == text &&
        other.isDone == isDone;
  }

  @override
  int get hashCode => Object.hash(id, text, isDone);
}

/// Local-first note entity stored in SQLite (`notes` table).
@immutable
class NoteModel {
  const NoteModel({
    required this.id,
    this.title = '',
    this.content = '',
    this.checklist = const [],
    this.tags = const [],
    this.color = NoteColor.none,
    this.isPinned = false,
    this.isArchived = false,
    this.isTrashed = false,
    this.trashedAt,
    this.isLocked = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String content;
  final List<NoteChecklistItem> checklist;
  final List<String> tags;
  final NoteColor color;
  final bool isPinned;
  final bool isArchived;
  final bool isTrashed;
  final DateTime? trashedAt;
  final bool isLocked;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Effective timestamp when this note entered the trash.
  DateTime get effectiveTrashedAt => trashedAt ?? updatedAt;

  bool get hasChecklist => checklist.isNotEmpty;

  int get checklistCompletedCount =>
      checklist.where((item) => item.isDone).length;

  int get checklistTotalCount => checklist.length;

  bool get isEmpty =>
      title.trim().isEmpty &&
      content.trim().isEmpty &&
      checklist.every((item) => item.text.trim().isEmpty);

  String get displayTitle {
    final trimmed = title.trim();
    if (trimmed.isNotEmpty) return trimmed;
    final firstLine = content
        .split('\n')
        .map((line) => line.trim())
        .firstWhere((line) => line.isNotEmpty, orElse: () => '');
    if (firstLine.isNotEmpty) return firstLine;
    if (checklist.isNotEmpty) return 'Checklist';
    return 'Untitled note';
  }

  String get previewText {
    final trimmedContent = content.trim();
    if (trimmedContent.isNotEmpty) {
      if (title.trim().isEmpty) {
        final lines = trimmedContent.split('\n').skip(1).join('\n').trim();
        return lines;
      }
      return trimmedContent;
    }
    return '';
  }

  int get wordCount {
    final parts = <String>[
      if (title.trim().isNotEmpty) title.trim(),
      if (content.trim().isNotEmpty) content.trim(),
      for (final item in checklist)
        if (item.text.trim().isNotEmpty) item.text.trim(),
    ];
    if (parts.isEmpty) return 0;
    return parts
        .join(' ')
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .length;
  }

  /// Plain-text representation for copying or sharing, with Markdown syntax stripped.
  String toPlainText() {
    final buffer = StringBuffer();
    if (title.trim().isNotEmpty) {
      buffer.writeln(stripMarkdown(title.trim()));
    }
    if (content.trim().isNotEmpty) {
      if (buffer.isNotEmpty) buffer.writeln();
      buffer.writeln(stripMarkdown(content.trim()));
    }
    if (checklist.isNotEmpty) {
      if (buffer.isNotEmpty) buffer.writeln();
      for (final item in checklist) {
        final mark = item.isDone ? 'x' : ' ';
        buffer.writeln('[$mark] ${stripMarkdown(item.text)}');
      }
    }
    if (tags.isNotEmpty) {
      if (buffer.isNotEmpty) buffer.writeln();
      buffer.write(tags.map((t) => '#$t').join(' '));
    }
    return buffer.toString().trim();
  }

  /// Markdown representation preserving formatting syntax, headings, and task lists.
  String toMarkdown() {
    final buffer = StringBuffer();
    if (title.trim().isNotEmpty) {
      buffer.writeln('# ${title.trim()}');
    }
    if (content.trim().isNotEmpty) {
      if (buffer.isNotEmpty) buffer.writeln();
      buffer.writeln(content.trim());
    }
    if (checklist.isNotEmpty) {
      if (buffer.isNotEmpty) buffer.writeln();
      for (final item in checklist) {
        final mark = item.isDone ? 'x' : ' ';
        buffer.writeln('- [$mark] ${item.text}');
      }
    }
    if (tags.isNotEmpty) {
      if (buffer.isNotEmpty) buffer.writeln();
      buffer.write(tags.map((t) => '#$t').join(' '));
    }
    return buffer.toString().trim();
  }

  NoteModel copyWith({
    String? id,
    String? title,
    String? content,
    List<NoteChecklistItem>? checklist,
    List<String>? tags,
    NoteColor? color,
    bool? isPinned,
    bool? isArchived,
    bool? isTrashed,
    DateTime? trashedAt,
    bool clearTrashedAt = false,
    bool? isLocked,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return NoteModel(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      checklist: checklist ?? this.checklist,
      tags: tags ?? this.tags,
      color: color ?? this.color,
      isPinned: isPinned ?? this.isPinned,
      isArchived: isArchived ?? this.isArchived,
      isTrashed: isTrashed ?? this.isTrashed,
      trashedAt: clearTrashedAt ? null : (trashedAt ?? this.trashedAt),
      isLocked: isLocked ?? this.isLocked,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap(String userId) {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'content': content,
      'checklist_json': jsonEncode(checklist.map((e) => e.toJson()).toList()),
      'tags_json': jsonEncode(tags),
      'color': color.name,
      'is_pinned': isPinned ? 1 : 0,
      'is_archived': isArchived ? 1 : 0,
      'is_trashed': isTrashed ? 1 : 0,
      'trashed_at': trashedAt?.toIso8601String(),
      'is_locked': isLocked ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory NoteModel.fromMap(Map<String, Object?> row) {
    final checklistRaw = row['checklist_json'] as String? ?? '[]';
    final tagsRaw = row['tags_json'] as String? ?? '[]';

    List<NoteChecklistItem> checklist = const [];
    try {
      final decoded = jsonDecode(checklistRaw);
      if (decoded is List) {
        checklist = decoded
            .whereType<Map>()
            .map((e) => NoteChecklistItem.fromJson(e.cast<String, Object?>()))
            .toList();
      }
    } catch (_) {
      checklist = const [];
    }

    List<String> tags = const [];
    try {
      final decoded = jsonDecode(tagsRaw);
      if (decoded is List) {
        tags = decoded
            .map((e) => e.toString().trim())
            .where((t) => t.isNotEmpty)
            .toList();
      }
    } catch (_) {
      tags = const [];
    }

    final createdRaw = row['created_at'] as String?;
    final updatedRaw = row['updated_at'] as String?;
    final trashedRaw = row['trashed_at'] as String?;
    final fallbackNow = DateTime.now();

    return NoteModel(
      id: row['id'] as String,
      title: row['title'] as String? ?? '',
      content: row['content'] as String? ?? '',
      checklist: checklist,
      tags: tags,
      color: NoteColor.fromName(row['color'] as String?),
      isPinned: (row['is_pinned'] as int? ?? 0) == 1,
      isArchived: (row['is_archived'] as int? ?? 0) == 1,
      isTrashed: (row['is_trashed'] as int? ?? 0) == 1,
      trashedAt: trashedRaw != null ? DateTime.tryParse(trashedRaw) : null,
      isLocked: (row['is_locked'] as int? ?? 0) == 1,
      createdAt: (createdRaw != null ? DateTime.tryParse(createdRaw) : null) ??
          fallbackNow,
      updatedAt: (updatedRaw != null ? DateTime.tryParse(updatedRaw) : null) ??
          fallbackNow,
    );
  }
}
