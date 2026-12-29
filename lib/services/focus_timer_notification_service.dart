import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/focus_session_model.dart';

/// Platform abstraction for scheduling native focus timer alarms and notifications.
abstract class FocusTimerNotificationBackend {
  Future<void> schedule({
    required DateTime endAt,
    required FocusTimerMode mode,
    required int durationMinutes,
    String? taskTitle,
  });

  Future<void> cancel();

  Future<void> dismissAllNotifications();
}

/// Android `MethodChannel` implementation backed by `FocusTimerScheduler.kt`.
class MethodChannelFocusTimerNotificationBackend
    implements FocusTimerNotificationBackend {
  MethodChannelFocusTimerNotificationBackend({
    MethodChannel? channel,
  }) : _channel = channel ?? const MethodChannel(_channelName);

  static const String _channelName = 'com.perdidev.hihuu/focus_timer';
  final MethodChannel _channel;

  bool get _isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> schedule({
    required DateTime endAt,
    required FocusTimerMode mode,
    required int durationMinutes,
    String? taskTitle,
  }) async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('scheduleFocusTimer', {
        'endAtMillis': endAt.millisecondsSinceEpoch,
        'mode': mode.name,
        'durationMinutes': durationMinutes,
        'taskTitle': taskTitle,
      });
    } on PlatformException {
      // Ignore transient platform failures; wall-clock persistence still works.
    } on MissingPluginException {
      // Ignore in tests or unsupported hosts.
    }
  }

  @override
  Future<void> cancel() async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('cancelFocusTimer');
    } on PlatformException {
      // Ignore transient platform failures.
    } on MissingPluginException {
      // Ignore in tests or unsupported hosts.
    }
  }

  @override
  Future<void> dismissAllNotifications() async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('dismissFocusNotifications');
    } on PlatformException {
      // Ignore transient platform failures.
    } on MissingPluginException {
      // Ignore in tests or unsupported hosts.
    }
  }
}

/// Thin wrapper service injected into `FocusController`.
class FocusTimerNotificationService {
  FocusTimerNotificationService({
    FocusTimerNotificationBackend? backend,
  }) : _backend = backend ?? MethodChannelFocusTimerNotificationBackend();

  final FocusTimerNotificationBackend _backend;

  Future<void> schedule({
    required DateTime endAt,
    required FocusTimerMode mode,
    required int durationMinutes,
    String? taskTitle,
  }) =>
      _backend.schedule(
        endAt: endAt,
        mode: mode,
        durationMinutes: durationMinutes,
        taskTitle: taskTitle,
      );

  Future<void> cancel() => _backend.cancel();

  Future<void> dismissAllNotifications() => _backend.dismissAllNotifications();
}
