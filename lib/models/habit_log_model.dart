class HabitLogModel {
  const HabitLogModel({
    required this.id,
    required this.habitId,
    required this.userId,
    required this.dateKey,
    this.completedCount = 0,
    this.isCompleted = false,
    this.isSkipped = false,
    this.completedAt,
    this.note = '',
  });

  final String id;
  final String habitId;
  final String userId;

  /// Local date key in `YYYY-MM-DD` format.
  final String dateKey;
  final int completedCount;
  final bool isCompleted;
  final bool isSkipped;
  final DateTime? completedAt;
  final String note;

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime? parseDateKey(String dateKey) {
    final parts = dateKey.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  HabitLogModel copyWith({
    String? id,
    String? habitId,
    String? userId,
    String? dateKey,
    int? completedCount,
    bool? isCompleted,
    bool? isSkipped,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    String? note,
  }) {
    return HabitLogModel(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      userId: userId ?? this.userId,
      dateKey: dateKey ?? this.dateKey,
      completedCount: completedCount ?? this.completedCount,
      isCompleted: isCompleted ?? this.isCompleted,
      isSkipped: isSkipped ?? this.isSkipped,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      note: note ?? this.note,
    );
  }

  Map<String, Object?> toMap({String? overrideUserId}) {
    return {
      'id': id,
      'habit_id': habitId,
      'user_id': overrideUserId ?? userId,
      'date_key': dateKey,
      'completed_count': completedCount,
      'is_completed': isCompleted ? 1 : 0,
      'is_skipped': isSkipped ? 1 : 0,
      'completed_at': completedAt?.toIso8601String(),
      'note': note,
    };
  }

  factory HabitLogModel.fromMap(Map<String, Object?> map) {
    final completedAtRaw = map['completed_at'] as String?;
    return HabitLogModel(
      id: map['id'] as String,
      habitId: map['habit_id'] as String,
      userId: (map['user_id'] as String?) ?? '',
      dateKey: map['date_key'] as String,
      completedCount: (map['completed_count'] as num?)?.toInt() ?? 0,
      isCompleted: ((map['is_completed'] as num?)?.toInt() ?? 0) == 1,
      isSkipped: ((map['is_skipped'] as num?)?.toInt() ?? 0) == 1,
      completedAt:
          completedAtRaw != null ? DateTime.tryParse(completedAtRaw) : null,
      note: (map['note'] as String?) ?? '',
    );
  }
}
