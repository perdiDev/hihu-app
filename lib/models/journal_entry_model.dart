import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'note_model.dart';

/// Optional mood tag for a journal entry.
enum JournalMood {
  none('None', ''),
  great('Hebat', '😊'),
  good('Baik', '🙂'),
  neutral('Biasa', '😐'),
  low('Kurang', '😔'),
  stressed('Stres', '😫');

  const JournalMood(this.label, this.emoji);

  final String label;
  final String emoji;

  static JournalMood fromName(String? name) {
    if (name == null || name.isEmpty) return JournalMood.none;
    return JournalMood.values.firstWhere(
      (m) => m.name == name,
      orElse: () => JournalMood.none,
    );
  }
}

/// Answer for a single prompt section inside a [JournalEntryModel].
@immutable
class JournalSectionAnswer {
  const JournalSectionAnswer({
    required this.id,
    required this.title,
    this.hint = '',
    this.answer = '',
  });

  final String id;
  final String title;
  final String hint;
  final String answer;

  JournalSectionAnswer copyWith({
    String? id,
    String? title,
    String? hint,
    String? answer,
  }) {
    return JournalSectionAnswer(
      id: id ?? this.id,
      title: title ?? this.title,
      hint: hint ?? this.hint,
      answer: answer ?? this.answer,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'hint': hint,
        'answer': answer,
      };

  factory JournalSectionAnswer.fromJson(Map<String, Object?> json) {
    return JournalSectionAnswer(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      hint: json['hint'] as String? ?? '',
      answer: json['answer'] as String? ?? '',
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is JournalSectionAnswer &&
        other.id == id &&
        other.title == title &&
        other.hint == hint &&
        other.answer == answer;
  }

  @override
  int get hashCode => Object.hash(id, title, hint, answer);
}

/// Local-first journal entry entity stored in SQLite (`journals` table).
@immutable
class JournalEntryModel {
  const JournalEntryModel({
    required this.id,
    required this.dateKey,
    this.templateId,
    this.templateName = '',
    this.title = '',
    this.content = '',
    this.sections = const [],
    this.mood = JournalMood.none,
    this.tags = const [],
    this.color = NoteColor.none,
    this.isPinned = false,
    this.isLocked = false,
    this.isTrashed = false,
    this.trashedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// Calendar date key in `YYYY-MM-DD` format.
  final String dateKey;
  final String? templateId;

  /// Snapshot of the template name so history stays readable if edited/deleted.
  final String templateName;
  final String title;
  final String content;
  final List<JournalSectionAnswer> sections;
  final JournalMood mood;
  final List<String> tags;
  final NoteColor color;
  final bool isPinned;
  final bool isLocked;
  final bool isTrashed;
  final DateTime? trashedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Effective timestamp when this journal entered the trash.
  DateTime get effectiveTrashedAt => trashedAt ?? updatedAt;

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime parseDateKey(String dateKey) {
    final parts = dateKey.split('-');
    if (parts.length == 3) {
      final y = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      final d = int.tryParse(parts[2]);
      if (y != null && m != null && d != null) {
        return DateTime(y, m, d);
      }
    }
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime get date => parseDateKey(dateKey);

  bool get isEmpty =>
      title.trim().isEmpty &&
      content.trim().isEmpty &&
      sections.every((s) => s.answer.trim().isEmpty);

  String get displayTitle {
    final trimmed = title.trim();
    if (trimmed.isNotEmpty) return trimmed;
    final tpl = templateName.trim();
    if (tpl.isNotEmpty) return tpl;
    for (final s in sections) {
      final ans = s.answer.trim();
      if (ans.isNotEmpty) {
        return ans.split('\n').first.trim();
      }
    }
    final firstLine = content
        .split('\n')
        .map((line) => line.trim())
        .firstWhere((line) => line.isNotEmpty, orElse: () => '');
    if (firstLine.isNotEmpty) return firstLine;
    return 'Journal';
  }

  String get previewText {
    final parts = <String>[];
    for (final s in sections) {
      final ans = s.answer.trim();
      if (ans.isNotEmpty) parts.add(ans);
    }
    final body = content.trim();
    if (body.isNotEmpty) parts.add(body);
    return parts.join('\n').trim();
  }

  /// Combined text for extracting tags & `[[note:id|title]]` / `[[task:id|title]]` links.
  String get combinedText {
    final buffer = StringBuffer();
    if (content.trim().isNotEmpty) buffer.writeln(content);
    for (final s in sections) {
      if (s.answer.trim().isNotEmpty) buffer.writeln(s.answer);
    }
    return buffer.toString();
  }

  String toPlainText() {
    final buffer = StringBuffer();
    if (title.trim().isNotEmpty) buffer.writeln(title.trim());
    if (templateName.trim().isNotEmpty) {
      buffer.writeln('${templateName.trim()} • $dateKey');
    } else {
      buffer.writeln(dateKey);
    }
    if (mood != JournalMood.none) {
      buffer.writeln('${mood.emoji} ${mood.label}');
    }
    for (final s in sections) {
      if (s.answer.trim().isEmpty) continue;
      buffer.writeln();
      buffer.writeln(s.title);
      buffer.writeln(s.answer.trim());
    }
    if (content.trim().isNotEmpty) {
      buffer.writeln();
      buffer.writeln(content.trim());
    }
    if (tags.isNotEmpty) {
      buffer.writeln();
      buffer.write(tags.map((t) => '#$t').join(' '));
    }
    return buffer.toString().trim();
  }

  JournalEntryModel copyWith({
    String? id,
    String? dateKey,
    String? templateId,
    bool clearTemplateId = false,
    String? templateName,
    String? title,
    String? content,
    List<JournalSectionAnswer>? sections,
    JournalMood? mood,
    List<String>? tags,
    NoteColor? color,
    bool? isPinned,
    bool? isLocked,
    bool? isTrashed,
    DateTime? trashedAt,
    bool clearTrashedAt = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return JournalEntryModel(
      id: id ?? this.id,
      dateKey: dateKey ?? this.dateKey,
      templateId: clearTemplateId ? null : (templateId ?? this.templateId),
      templateName: templateName ?? this.templateName,
      title: title ?? this.title,
      content: content ?? this.content,
      sections: sections ?? this.sections,
      mood: mood ?? this.mood,
      tags: tags ?? this.tags,
      color: color ?? this.color,
      isPinned: isPinned ?? this.isPinned,
      isLocked: isLocked ?? this.isLocked,
      isTrashed: isTrashed ?? this.isTrashed,
      trashedAt: clearTrashedAt ? null : (trashedAt ?? this.trashedAt),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap(String userId) {
    return {
      'id': id,
      'user_id': userId,
      'date_key': dateKey,
      'template_id': templateId,
      'template_name': templateName,
      'title': title,
      'content': content,
      'sections_json': jsonEncode(sections.map((s) => s.toJson()).toList()),
      'mood': mood.name,
      'tags_json': jsonEncode(tags),
      'color': color.name,
      'is_pinned': isPinned ? 1 : 0,
      'is_locked': isLocked ? 1 : 0,
      'is_trashed': isTrashed ? 1 : 0,
      'trashed_at': trashedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory JournalEntryModel.fromMap(Map<String, Object?> row) {
    final sectionsRaw = row['sections_json'] as String? ?? '[]';
    final tagsRaw = row['tags_json'] as String? ?? '[]';

    List<JournalSectionAnswer> sections = const [];
    try {
      final decoded = jsonDecode(sectionsRaw);
      if (decoded is List) {
        sections = decoded
            .whereType<Map>()
            .map((e) => JournalSectionAnswer.fromJson(e.cast<String, Object?>()))
            .toList();
      }
    } catch (_) {
      sections = const [];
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

    return JournalEntryModel(
      id: row['id'] as String,
      dateKey: row['date_key'] as String? ?? formatDateKey(fallbackNow),
      templateId: row['template_id'] as String?,
      templateName: row['template_name'] as String? ?? '',
      title: row['title'] as String? ?? '',
      content: row['content'] as String? ?? '',
      sections: sections,
      mood: JournalMood.fromName(row['mood'] as String?),
      tags: tags,
      color: NoteColor.fromName(row['color'] as String?),
      isPinned: (row['is_pinned'] as int? ?? 0) == 1,
      isLocked: (row['is_locked'] as int? ?? 0) == 1,
      isTrashed: (row['is_trashed'] as int? ?? 0) == 1,
      trashedAt: trashedRaw != null ? DateTime.tryParse(trashedRaw) : null,
      createdAt: (createdRaw != null ? DateTime.tryParse(createdRaw) : null) ??
          fallbackNow,
      updatedAt: (updatedRaw != null ? DateTime.tryParse(updatedRaw) : null) ??
          fallbackNow,
    );
  }
}
