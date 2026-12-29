import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/notification_sound_model.dart';
import 'package:hihuu/providers/notification_sounds_controller.dart';
import 'package:hihuu/services/notification_sound_service.dart';

class _FakeSoundBackend implements NotificationSoundBackend {
  final Map<NotificationSoundCategory, String> assignments = {
    NotificationSoundCategory.todo: 'notif_hihuu',
    NotificationSoundCategory.habit: 'notif_hihuu',
    NotificationSoundCategory.journal: 'notif_hihuu',
  };
  final List<NotificationSoundItem> custom = [];
  bool journalEnabled = false;
  int journalHour = 21;
  int journalMinute = 0;
  String? lastPreviewed;
  final List<NotificationSoundCategory> testNotificationsSent = [];

  @override
  Future<void> configureJournalReminder({
    required bool enabled,
    required int hour,
    required int minute,
  }) async {
    journalEnabled = enabled;
    journalHour = hour;
    journalMinute = minute;
  }

  @override
  Future<bool> deleteCustomSound(String soundId) async {
    final before = custom.length;
    custom.removeWhere((s) => s.id == soundId);
    for (final cat in NotificationSoundCategory.values) {
      if (assignments[cat] == soundId) {
        assignments[cat] = cat.defaultBuiltInSoundId;
      }
    }
    return custom.length < before;
  }

  @override
  Future<NotificationSoundState> getState() async => NotificationSoundState(
        assignments: Map.of(assignments),
        customSounds: List.of(custom),
        journalReminderEnabled: journalEnabled,
        journalReminderHour: journalHour,
        journalReminderMinute: journalMinute,
      );

  @override
  Future<NotificationSoundItem?> importSound() async {
    const item = NotificationSoundItem(
      id: 'custom_test123',
      name: 'My Chime',
      isCustom: true,
      sizeBytes: 24576,
    );
    custom.add(item);
    return item;
  }

  @override
  Future<bool> previewSound(String soundId) async {
    lastPreviewed = soundId;
    return true;
  }

  @override
  Future<bool> renameCustomSound(String soundId, String newName) async {
    final idx = custom.indexWhere((s) => s.id == soundId);
    if (idx < 0) return false;
    custom[idx] = custom[idx].copyWith(name: newName);
    return true;
  }

  @override
  Future<void> sendTestNotification(NotificationSoundCategory category) async {
    testNotificationsSent.add(category);
  }

  @override
  Future<String> setCategorySound(
    NotificationSoundCategory category,
    String soundId,
  ) async {
    assignments[category] = soundId;
    return soundId;
  }

  @override
  Future<void> stopPreview() async {
    lastPreviewed = null;
  }
}

void main() {
  test('provides 16 unique built-in default notification sounds including Hihuu Chime', () {
    final sounds = NotificationSoundItem.builtInSounds;
    expect(sounds.length, 16);
    expect(sounds.map((s) => s.id).toSet().length, 16);
    expect(sounds.first.id, 'notif_hihuu');
    for (final cat in NotificationSoundCategory.values) {
      expect(
        sounds.any((s) => s.id == cat.defaultBuiltInSoundId),
        isTrue,
        reason: 'Default sound for ${cat.name} must exist in builtInSounds',
      );
    }
  });

  test('controller loads, assigns categories, imports, renames, and deletes', () async {
    final backend = _FakeSoundBackend();
    final controller = NotificationSoundsController(backend: backend);
    await controller.load();

    expect(controller.isLoaded, isTrue);
    expect(controller.soundIdFor(NotificationSoundCategory.todo), 'notif_hihuu');
    expect(controller.soundIdFor(NotificationSoundCategory.habit), 'notif_hihuu');
    expect(controller.soundIdFor(NotificationSoundCategory.journal), 'notif_hihuu');

    await controller.setCategorySound(NotificationSoundCategory.habit, 'notif_kalimba_note');
    expect(controller.soundFor(NotificationSoundCategory.habit).name, 'Kalimba Note');

    final imported = await controller.importSound();
    expect(imported, isNotNull);
    expect(controller.customSounds.length, 1);

    await controller.setCategorySound(NotificationSoundCategory.journal, imported!.id);
    expect(controller.soundIdFor(NotificationSoundCategory.journal), imported.id);

    final renamed = await controller.renameCustomSound(imported.id, 'Morning Bell');
    expect(renamed, isTrue);
    expect(controller.soundFor(NotificationSoundCategory.journal).name, 'Morning Bell');

    final deleted = await controller.deleteCustomSound(imported.id);
    expect(deleted, isTrue);
    expect(controller.customSounds, isEmpty);
    // Deleting the active custom sound falls back to the category default.
    expect(
      controller.soundIdFor(NotificationSoundCategory.journal),
      NotificationSoundCategory.journal.defaultBuiltInSoundId,
    );

    await controller.setJournalReminder(enabled: true, hour: 20, minute: 30);
    expect(controller.journalReminderEnabled, isTrue);
    expect(controller.journalReminderTimeFormatted, '20:30');

    await controller.sendTestNotification(NotificationSoundCategory.todo);
    expect(backend.testNotificationsSent, [NotificationSoundCategory.todo]);

    controller.dispose();
  });
}
