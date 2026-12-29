import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/notification_sound_model.dart';

/// Snapshot returned by the native notification sound manager.
class NotificationSoundState {
  const NotificationSoundState({
    required this.assignments,
    required this.customSounds,
    required this.journalReminderEnabled,
    required this.journalReminderHour,
    required this.journalReminderMinute,
  });

  final Map<NotificationSoundCategory, String> assignments;
  final List<NotificationSoundItem> customSounds;
  final bool journalReminderEnabled;
  final int journalReminderHour;
  final int journalReminderMinute;

  factory NotificationSoundState.defaults() => NotificationSoundState(
        assignments: {
          NotificationSoundCategory.todo:
              NotificationSoundCategory.todo.defaultBuiltInSoundId,
          NotificationSoundCategory.habit:
              NotificationSoundCategory.habit.defaultBuiltInSoundId,
          NotificationSoundCategory.journal:
              NotificationSoundCategory.journal.defaultBuiltInSoundId,
        },
        customSounds: const [],
        journalReminderEnabled: false,
        journalReminderHour: 21,
        journalReminderMinute: 0,
      );
}

/// Platform abstraction for managing built-in & imported notification sounds.
abstract class NotificationSoundBackend {
  Future<NotificationSoundState> getState();
  Future<String> setCategorySound(
    NotificationSoundCategory category,
    String soundId,
  );
  Future<bool> previewSound(String soundId);
  Future<void> stopPreview();
  Future<NotificationSoundItem?> importSound();
  Future<bool> renameCustomSound(String soundId, String newName);
  Future<bool> deleteCustomSound(String soundId);
  Future<void> configureJournalReminder({
    required bool enabled,
    required int hour,
    required int minute,
  });
  Future<void> sendTestNotification(NotificationSoundCategory category);
}

class MethodChannelNotificationSoundBackend
    implements NotificationSoundBackend {
  MethodChannelNotificationSoundBackend({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(_channelName);

  static const String _channelName = 'com.perdidev.hihuu/notification_sounds';
  final MethodChannel _channel;

  bool get _isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<NotificationSoundState> getState() async {
    if (!_isSupported) return NotificationSoundState.defaults();
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>('getState');
      if (map == null) return NotificationSoundState.defaults();

      final rawAssignments =
          map['assignments'] as Map<dynamic, dynamic>? ?? const {};
      final assignments = <NotificationSoundCategory, String>{
        for (final cat in NotificationSoundCategory.values)
          cat: (rawAssignments[cat.key] as String?)?.isNotEmpty == true
              ? rawAssignments[cat.key] as String
              : cat.defaultBuiltInSoundId,
      };

      final rawCustom = map['customSounds'] as List<dynamic>? ?? const [];
      final customSounds = rawCustom
          .whereType<Map<dynamic, dynamic>>()
          .map(NotificationSoundItem.fromCustomMap)
          .where((s) => s.id.isNotEmpty)
          .toList();

      return NotificationSoundState(
        assignments: assignments,
        customSounds: customSounds,
        journalReminderEnabled:
            map['journalReminderEnabled'] as bool? ?? false,
        journalReminderHour:
            ((map['journalReminderHour'] as num?)?.toInt() ?? 21).clamp(0, 23),
        journalReminderMinute:
            ((map['journalReminderMinute'] as num?)?.toInt() ?? 0).clamp(0, 59),
      );
    } on PlatformException {
      return NotificationSoundState.defaults();
    } on MissingPluginException {
      return NotificationSoundState.defaults();
    }
  }

  @override
  Future<String> setCategorySound(
    NotificationSoundCategory category,
    String soundId,
  ) async {
    if (!_isSupported) return soundId;
    try {
      final resolved = await _channel.invokeMethod<String>(
        'setCategorySound',
        {'category': category.key, 'soundId': soundId},
      );
      return resolved ?? soundId;
    } on PlatformException {
      return category.defaultBuiltInSoundId;
    } on MissingPluginException {
      return soundId;
    }
  }

  @override
  Future<bool> previewSound(String soundId) async {
    if (!_isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'previewSound',
            {'soundId': soundId},
          ) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> stopPreview() async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('stopPreview');
    } on PlatformException {
      // Ignore.
    } on MissingPluginException {
      // Ignore.
    }
  }

  @override
  Future<NotificationSoundItem?> importSound() async {
    if (!_isSupported) return null;
    try {
      final map =
          await _channel.invokeMapMethod<String, dynamic>('importSound');
      if (map == null) return null;
      final item = NotificationSoundItem.fromCustomMap(map);
      return item.id.isEmpty ? null : item;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<bool> renameCustomSound(String soundId, String newName) async {
    if (!_isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'renameCustomSound',
            {'soundId': soundId, 'name': newName},
          ) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> deleteCustomSound(String soundId) async {
    if (!_isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'deleteCustomSound',
            {'soundId': soundId},
          ) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> configureJournalReminder({
    required bool enabled,
    required int hour,
    required int minute,
  }) async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>(
        'configureJournalReminder',
        {
          'enabled': enabled,
          'hour': hour.clamp(0, 23),
          'minute': minute.clamp(0, 59),
        },
      );
    } on PlatformException {
      // Ignore.
    } on MissingPluginException {
      // Ignore.
    }
  }

  @override
  Future<void> sendTestNotification(NotificationSoundCategory category) async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>(
        'sendTestNotification',
        {'category': category.key},
      );
    } on PlatformException {
      // Ignore.
    } on MissingPluginException {
      // Ignore.
    }
  }
}
