import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../models/notification_sound_model.dart';
import '../services/notification_sound_service.dart';

/// Holds notification sound assignments (Todo, Habit, Journal), the 15 built-in
/// sounds, user-imported custom sounds, journal reminder schedule, and preview state.
class NotificationSoundsController extends ChangeNotifier {
  NotificationSoundsController({NotificationSoundBackend? backend})
      : _backend = backend ?? MethodChannelNotificationSoundBackend();

  final NotificationSoundBackend _backend;

  bool _loaded = false;
  bool get isLoaded => _loaded;

  bool _isImporting = false;
  bool get isImporting => _isImporting;

  String? _previewingSoundId;
  String? get previewingSoundId => _previewingSoundId;
  Timer? _previewClearTimer;

  Map<NotificationSoundCategory, String> _assignments = {
    NotificationSoundCategory.todo:
        NotificationSoundCategory.todo.defaultBuiltInSoundId,
    NotificationSoundCategory.habit:
        NotificationSoundCategory.habit.defaultBuiltInSoundId,
    NotificationSoundCategory.journal:
        NotificationSoundCategory.journal.defaultBuiltInSoundId,
  };

  List<NotificationSoundItem> _customSounds = const [];
  List<NotificationSoundItem> get customSounds =>
      List.unmodifiable(_customSounds);

  List<NotificationSoundItem> get builtInSounds =>
      NotificationSoundItem.builtInSounds;

  List<NotificationSoundItem> get allSounds => [
        NotificationSoundItem.systemDefault,
        ...NotificationSoundItem.builtInSounds,
        ..._customSounds,
      ];

  bool _journalReminderEnabled = false;
  bool get journalReminderEnabled => _journalReminderEnabled;

  int _journalReminderHour = 21;
  int get journalReminderHour => _journalReminderHour;

  int _journalReminderMinute = 0;
  int get journalReminderMinute => _journalReminderMinute;

  TimeOfDay get journalReminderTime =>
      TimeOfDay(hour: _journalReminderHour, minute: _journalReminderMinute);

  String get journalReminderTimeFormatted =>
      '${_journalReminderHour.toString().padLeft(2, '0')}:'
      '${_journalReminderMinute.toString().padLeft(2, '0')}';

  Future<void> load() async {
    final state = await _backend.getState();
    _assignments = Map.of(state.assignments);
    _customSounds = List.of(state.customSounds);
    _journalReminderEnabled = state.journalReminderEnabled;
    _journalReminderHour = state.journalReminderHour;
    _journalReminderMinute = state.journalReminderMinute;
    _loaded = true;
    notifyListeners();
  }

  String soundIdFor(NotificationSoundCategory category) {
    return _assignments[category] ?? category.defaultBuiltInSoundId;
  }

  NotificationSoundItem soundById(String soundId) {
    if (soundId == NotificationSoundItem.systemDefault.id) {
      return NotificationSoundItem.systemDefault;
    }
    for (final s in NotificationSoundItem.builtInSounds) {
      if (s.id == soundId) return s;
    }
    for (final s in _customSounds) {
      if (s.id == soundId) return s;
    }
    return NotificationSoundItem.builtInSounds.first;
  }

  NotificationSoundItem soundFor(NotificationSoundCategory category) {
    return soundById(soundIdFor(category));
  }

  Future<void> setCategorySound(
    NotificationSoundCategory category,
    String soundId,
  ) async {
    final resolved = await _backend.setCategorySound(category, soundId);
    _assignments = {
      ..._assignments,
      category: resolved,
    };
    notifyListeners();
  }

  Future<void> resetAllToDefaults() async {
    for (final cat in NotificationSoundCategory.values) {
      final resolved = await _backend.setCategorySound(
        cat,
        cat.defaultBuiltInSoundId,
      );
      _assignments = {
        ..._assignments,
        cat: resolved,
      };
    }
    notifyListeners();
  }

  Future<void> togglePreview(String soundId) async {
    if (_previewingSoundId == soundId) {
      await stopPreview();
      return;
    }
    _previewClearTimer?.cancel();
    _previewingSoundId = soundId;
    notifyListeners();

    final started = await _backend.previewSound(soundId);
    if (!started) {
      _previewingSoundId = null;
      notifyListeners();
      return;
    }

    final item = soundById(soundId);
    final autoClearMs = (item.durationMs ?? 2500) + 350;
    _previewClearTimer = Timer(Duration(milliseconds: autoClearMs), () {
      if (_previewingSoundId == soundId) {
        _previewingSoundId = null;
        notifyListeners();
      }
    });
  }

  Future<void> stopPreview() async {
    _previewClearTimer?.cancel();
    _previewClearTimer = null;
    if (_previewingSoundId != null) {
      _previewingSoundId = null;
      notifyListeners();
    }
    await _backend.stopPreview();
  }

  Future<NotificationSoundItem?> importSound() async {
    if (_isImporting) return null;
    _isImporting = true;
    notifyListeners();
    try {
      final imported = await _backend.importSound();
      if (imported != null) {
        _customSounds = [..._customSounds, imported];
        notifyListeners();
      }
      return imported;
    } finally {
      _isImporting = false;
      notifyListeners();
    }
  }

  Future<bool> renameCustomSound(String soundId, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return false;
    final ok = await _backend.renameCustomSound(soundId, trimmed);
    if (ok) {
      _customSounds = _customSounds
          .map((s) => s.id == soundId ? s.copyWith(name: trimmed) : s)
          .toList();
      notifyListeners();
    }
    return ok;
  }

  Future<bool> deleteCustomSound(String soundId) async {
    if (_previewingSoundId == soundId) {
      await stopPreview();
    }
    final ok = await _backend.deleteCustomSound(soundId);
    if (ok) {
      _customSounds = _customSounds.where((s) => s.id != soundId).toList();
      final nextAssignments = Map<NotificationSoundCategory, String>.of(
        _assignments,
      );
      for (final cat in NotificationSoundCategory.values) {
        if (nextAssignments[cat] == soundId) {
          nextAssignments[cat] = cat.defaultBuiltInSoundId;
        }
      }
      _assignments = nextAssignments;
      notifyListeners();
    }
    return ok;
  }

  Future<void> setJournalReminder({
    bool? enabled,
    int? hour,
    int? minute,
  }) async {
    final nextEnabled = enabled ?? _journalReminderEnabled;
    final nextHour = (hour ?? _journalReminderHour).clamp(0, 23);
    final nextMinute = (minute ?? _journalReminderMinute).clamp(0, 59);
    _journalReminderEnabled = nextEnabled;
    _journalReminderHour = nextHour;
    _journalReminderMinute = nextMinute;
    notifyListeners();
    await _backend.configureJournalReminder(
      enabled: nextEnabled,
      hour: nextHour,
      minute: nextMinute,
    );
  }

  Future<void> sendTestNotification(NotificationSoundCategory category) =>
      _backend.sendTestNotification(category);

  @override
  void dispose() {
    _previewClearTimer?.cancel();
    unawaited(_backend.stopPreview());
    super.dispose();
  }
}
