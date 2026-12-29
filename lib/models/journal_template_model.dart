import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';

/// A single prompt section inside a [JournalTemplateModel].
@immutable
class JournalPromptSection {
  const JournalPromptSection({
    required this.id,
    required this.title,
    this.hint = '',
  });

  final String id;
  final String title;
  final String hint;

  JournalPromptSection copyWith({
    String? id,
    String? title,
    String? hint,
  }) {
    return JournalPromptSection(
      id: id ?? this.id,
      title: title ?? this.title,
      hint: hint ?? this.hint,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'hint': hint,
      };

  factory JournalPromptSection.fromJson(Map<String, Object?> json) {
    return JournalPromptSection(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      hint: json['hint'] as String? ?? '',
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is JournalPromptSection &&
        other.id == id &&
        other.title == title &&
        other.hint == hint;
  }

  @override
  int get hashCode => Object.hash(id, title, hint);
}

/// Reusable journal template stored in SQLite (`journal_templates` table).
@immutable
class JournalTemplateModel {
  const JournalTemplateModel({
    required this.id,
    required this.name,
    this.description = '',
    this.iconKey = 'book',
    this.colorHex = '#4F7CAC',
    this.sections = const [],
    this.defaultTags = const [],
    this.isDefault = false,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String description;
  final String iconKey;
  final String colorHex;
  final List<JournalPromptSection> sections;
  final List<String> defaultTags;
  final bool isDefault;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  Color get color {
    final clean = colorHex.replaceFirst('#', '').trim();
    if (clean.length == 6) {
      final parsed = int.tryParse('FF$clean', radix: 16);
      if (parsed != null) return Color(parsed);
    }
    if (clean.length == 8) {
      final parsed = int.tryParse(clean, radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return const Color(0xFF4F7CAC);
  }

  IconData get iconData => iconForKey(iconKey);

  static IconData iconForKey(String key) => switch (key) {
        'today' => LucideIcons.calendar,
        'week' => LucideIcons.calendarRange,
        'month' => LucideIcons.calendar,
        'work' => LucideIcons.briefcase,
        'heart' => LucideIcons.heart,
        'spark' => LucideIcons.sparkles,
        'bulb' => LucideIcons.lightbulb,
        'edit' => LucideIcons.filePenLine,
        _ => LucideIcons.bookOpen,
      };

  static const List<String> availableIconKeys = [
    'today',
    'week',
    'month',
    'work',
    'book',
    'heart',
    'spark',
    'bulb',
    'edit',
  ];

  static const List<String> availableColorHexes = [
    '#4F7CAC',
    '#10B981',
    '#F59E0B',
    '#8B5CF6',
    '#EC4899',
    '#EF4444',
    '#06B6D4',
    '#64748B',
  ];

  /// Built-in preset templates seeded once for every user.
  static List<JournalTemplateModel> defaultPresets({DateTime? now}) {
    final ts = now ?? DateTime.now();
    return [
      JournalTemplateModel(
        id: 'tpl_daily_reflection',
        name: 'Refleksi Harian',
        description: 'Catat momen penting, rasa syukur, dan pelajaran hari ini.',
        iconKey: 'today',
        colorHex: '#10B981',
        sections: const [
          JournalPromptSection(
            id: 'daily_highlight',
            title: 'Apa hal paling berkesan hari ini?',
            hint: 'Ceritakan momen, pencapaian, atau hal kecil yang berarti...',
          ),
          JournalPromptSection(
            id: 'daily_gratitude',
            title: 'Hal yang disyukuri hari ini',
            hint: 'Tulis 1–3 hal yang membuatmu bersyukur...',
          ),
          JournalPromptSection(
            id: 'daily_improve',
            title: 'Apa yang bisa diperbaiki besok?',
            hint: 'Satu langkah kecil untuk hari esok...',
          ),
        ],
        defaultTags: const ['harian'],
        isDefault: true,
        sortOrder: 0,
        createdAt: ts,
        updatedAt: ts,
      ),
      JournalTemplateModel(
        id: 'tpl_weekly_reflection',
        name: 'Refleksi Mingguan',
        description: 'Evaluasi progres, energi, dan fokus selama seminggu.',
        iconKey: 'week',
        colorHex: '#4F7CAC',
        sections: const [
          JournalPromptSection(
            id: 'weekly_wins',
            title: 'Pencapaian terbaik minggu ini',
            hint: 'Hal apa saja yang berhasil kamu selesaikan?',
          ),
          JournalPromptSection(
            id: 'weekly_challenges',
            title: 'Tantangan & pelajaran minggu ini',
            hint: 'Apa yang menghambat dan apa pelajaran utamanya?',
          ),
          JournalPromptSection(
            id: 'weekly_next',
            title: 'Fokus utama minggu depan',
            hint: 'Tulis 2–3 prioritas penting untuk minggu depan...',
          ),
        ],
        defaultTags: const ['mingguan'],
        isDefault: true,
        sortOrder: 1,
        createdAt: ts,
        updatedAt: ts,
      ),
      JournalTemplateModel(
        id: 'tpl_monthly_reflection',
        name: 'Refleksi Bulanan',
        description: 'Lihat gambaran besar pertumbuhanmu dalam satu bulan.',
        iconKey: 'month',
        colorHex: '#8B5CF6',
        sections: const [
          JournalPromptSection(
            id: 'monthly_summary',
            title: 'Ringkasan bulan ini',
            hint: 'Bagaimana perjalananmu secara keseluruhan bulan ini?',
          ),
          JournalPromptSection(
            id: 'monthly_growth',
            title: 'Hal baru yang dipelajari / berkembang',
            hint: 'Kebiasaan, keterampilan, atau sudut pandang baru...',
          ),
          JournalPromptSection(
            id: 'monthly_goals',
            title: 'Target & niat bulan depan',
            hint: 'Apa yang ingin kamu capai atau jaga bulan depan?',
          ),
        ],
        defaultTags: const ['bulanan'],
        isDefault: true,
        sortOrder: 2,
        createdAt: ts,
        updatedAt: ts,
      ),
      JournalTemplateModel(
        id: 'tpl_work_reflection',
        name: 'Refleksi Kerjaan',
        description: 'Dokumentasi progres, kendala, dan tindak lanjut pekerjaan.',
        iconKey: 'work',
        colorHex: '#F59E0B',
        sections: const [
          JournalPromptSection(
            id: 'work_done',
            title: 'Progres & pekerjaan selesai',
            hint: 'Tugas, keputusan, atau diskusi penting hari ini...',
          ),
          JournalPromptSection(
            id: 'work_blockers',
            title: 'Kendala / blocker yang ditemui',
            hint: 'Apa yang butuh bantuan, riset, atau keputusan?',
          ),
          JournalPromptSection(
            id: 'work_next',
            title: 'Rencana tindak lanjut berikutnya',
            hint: 'Langkah konkret selanjutnya...',
          ),
        ],
        defaultTags: const ['kerjaan'],
        isDefault: true,
        sortOrder: 3,
        createdAt: ts,
        updatedAt: ts,
      ),
    ];
  }

  JournalTemplateModel copyWith({
    String? id,
    String? name,
    String? description,
    String? iconKey,
    String? colorHex,
    List<JournalPromptSection>? sections,
    List<String>? defaultTags,
    bool? isDefault,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return JournalTemplateModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      iconKey: iconKey ?? this.iconKey,
      colorHex: colorHex ?? this.colorHex,
      sections: sections ?? this.sections,
      defaultTags: defaultTags ?? this.defaultTags,
      isDefault: isDefault ?? this.isDefault,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap(String userId) {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'description': description,
      'icon_key': iconKey,
      'color_hex': colorHex,
      'sections_json': jsonEncode(sections.map((s) => s.toJson()).toList()),
      'default_tags_json': jsonEncode(defaultTags),
      'is_default': isDefault ? 1 : 0,
      'sort_order': sortOrder,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory JournalTemplateModel.fromMap(Map<String, Object?> row) {
    final sectionsRaw = row['sections_json'] as String? ?? '[]';
    final tagsRaw = row['default_tags_json'] as String? ?? '[]';

    List<JournalPromptSection> sections = const [];
    try {
      final decoded = jsonDecode(sectionsRaw);
      if (decoded is List) {
        sections = decoded
            .whereType<Map>()
            .map((e) => JournalPromptSection.fromJson(e.cast<String, Object?>()))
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
    final fallbackNow = DateTime.now();

    return JournalTemplateModel(
      id: row['id'] as String,
      name: row['name'] as String? ?? '',
      description: row['description'] as String? ?? '',
      iconKey: row['icon_key'] as String? ?? 'book',
      colorHex: row['color_hex'] as String? ?? '#4F7CAC',
      sections: sections,
      defaultTags: tags,
      isDefault: (row['is_default'] as int? ?? 0) == 1,
      sortOrder: (row['sort_order'] as num?)?.toInt() ?? 0,
      createdAt: (createdRaw != null ? DateTime.tryParse(createdRaw) : null) ??
          fallbackNow,
      updatedAt: (updatedRaw != null ? DateTime.tryParse(updatedRaw) : null) ??
          fallbackNow,
    );
  }
}
