/// Categories that can each have their own customizable default notification sound.
enum NotificationSoundCategory {
  todo,
  habit,
  journal;

  String get key => name;

  String get defaultBuiltInSoundId => 'notif_hihuu';

  static NotificationSoundCategory? fromKey(String? raw) {
    switch (raw) {
      case 'todo':
        return NotificationSoundCategory.todo;
      case 'habit':
        return NotificationSoundCategory.habit;
      case 'journal':
        return NotificationSoundCategory.journal;
      default:
        return null;
    }
  }
}

/// Represents a built-in (bundled), system default, or user-imported notification sound.
class NotificationSoundItem {
  const NotificationSoundItem({
    required this.id,
    required this.name,
    this.subtitle = '',
    this.durationMs,
    this.isCustom = false,
    this.isSystem = false,
    this.sizeBytes,
    this.addedAtMillis,
  });

  final String id;
  final String name;
  final String subtitle;
  final int? durationMs;
  final bool isCustom;
  final bool isSystem;
  final int? sizeBytes;
  final int? addedAtMillis;

  String get durationLabel {
    final ms = durationMs;
    if (ms == null || ms <= 0) return '';
    final seconds = ms / 1000.0;
    return '${seconds.toStringAsFixed(seconds < 1 ? 2 : 1)}s';
  }

  String get sizeLabel {
    final bytes = sizeBytes;
    if (bytes == null || bytes <= 0) return '';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  factory NotificationSoundItem.fromCustomMap(Map<dynamic, dynamic> map) {
    return NotificationSoundItem(
      id: map['id'] as String? ?? '',
      name: (map['name'] as String?)?.trim().isNotEmpty == true
          ? (map['name'] as String).trim()
          : 'Custom Sound',
      isCustom: true,
      sizeBytes: (map['sizeBytes'] as num?)?.toInt(),
      addedAtMillis: (map['addedAtMillis'] as num?)?.toInt(),
    );
  }

  NotificationSoundItem copyWith({
    String? name,
    String? subtitle,
  }) {
    return NotificationSoundItem(
      id: id,
      name: name ?? this.name,
      subtitle: subtitle ?? this.subtitle,
      durationMs: durationMs,
      isCustom: isCustom,
      isSystem: isSystem,
      sizeBytes: sizeBytes,
      addedAtMillis: addedAtMillis,
    );
  }

  /// System default notification sound sentinel.
  static const NotificationSoundItem systemDefault = NotificationSoundItem(
    id: 'system',
    name: 'System Default',
    subtitle: 'Device tone',
    isSystem: true,
  );

  /// Bundled default notification sounds (matching `res/raw/notif_*.wav`).
  static const List<NotificationSoundItem> builtInSounds = [
    NotificationSoundItem(
      id: 'notif_hihuu',
      name: 'Hihuu Chime',
      subtitle: 'Signature tone',
      durationMs: 680,
    ),
    NotificationSoundItem(
      id: 'notif_soft_chime',
      name: 'Soft Chime',
      subtitle: 'Gentle bell',
      durationMs: 880,
    ),
    NotificationSoundItem(
      id: 'notif_bright_ping',
      name: 'Bright Ping',
      subtitle: 'Crisp glass',
      durationMs: 700,
    ),
    NotificationSoundItem(
      id: 'notif_morning_dew',
      name: 'Morning Dew',
      subtitle: 'Fresh rise',
      durationMs: 900,
    ),
    NotificationSoundItem(
      id: 'notif_water_drop',
      name: 'Water Drop',
      subtitle: 'Soft pop',
      durationMs: 260,
    ),
    NotificationSoundItem(
      id: 'notif_crystal_bell',
      name: 'Crystal Bell',
      subtitle: 'Shimmer',
      durationMs: 920,
    ),
    NotificationSoundItem(
      id: 'notif_warm_marimba',
      name: 'Warm Marimba',
      subtitle: 'Wood triad',
      durationMs: 720,
    ),
    NotificationSoundItem(
      id: 'notif_gentle_pulse',
      name: 'Gentle Pulse',
      subtitle: 'Calm double',
      durationMs: 650,
    ),
    NotificationSoundItem(
      id: 'notif_double_chime',
      name: 'Double Chime',
      subtitle: 'Ding-dong',
      durationMs: 850,
    ),
    NotificationSoundItem(
      id: 'notif_focus_ding',
      name: 'Focus Ding',
      subtitle: 'Resonant',
      durationMs: 1000,
    ),
    NotificationSoundItem(
      id: 'notif_zen_bowl',
      name: 'Zen Bowl',
      subtitle: 'Warm bowl',
      durationMs: 1250,
    ),
    NotificationSoundItem(
      id: 'notif_subtle_pop',
      name: 'Subtle Pop',
      subtitle: 'Minimal tap',
      durationMs: 160,
    ),
    NotificationSoundItem(
      id: 'notif_kalimba_note',
      name: 'Kalimba Note',
      subtitle: 'Thumb piano',
      durationMs: 820,
    ),
    NotificationSoundItem(
      id: 'notif_sunrise_arc',
      name: 'Sunrise Arc',
      subtitle: 'Warm chord',
      durationMs: 1020,
    ),
    NotificationSoundItem(
      id: 'notif_digital_blip',
      name: 'Digital Blip',
      subtitle: 'Clean dual',
      durationMs: 300,
    ),
    NotificationSoundItem(
      id: 'notif_alert_spark',
      name: 'Alert Spark',
      subtitle: 'Bright alert',
      durationMs: 740,
    ),
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NotificationSoundItem && other.id == id);

  @override
  int get hashCode => id.hashCode;
}
