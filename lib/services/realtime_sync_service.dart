import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

enum RealtimeEventType {
  connected,
  pong,
  tasksUpdated,
  calendarUpdated,
  syncStatus,
  unknown;

  static RealtimeEventType fromWire(String? raw) {
    return switch (raw) {
      'connected' => RealtimeEventType.connected,
      'pong' => RealtimeEventType.pong,
      'tasks.updated' => RealtimeEventType.tasksUpdated,
      'calendar.updated' => RealtimeEventType.calendarUpdated,
      'sync.status' => RealtimeEventType.syncStatus,
      _ => RealtimeEventType.unknown,
    };
  }
}

@immutable
class RealtimeSyncEvent {
  const RealtimeSyncEvent({
    required this.type,
    required this.ts,
    this.data = const {},
  });

  final RealtimeEventType type;
  final int ts;
  final Map<String, Object?> data;

  factory RealtimeSyncEvent.fromJson(Map<String, Object?> json) {
    final rawData = json['data'];
    return RealtimeSyncEvent(
      type: RealtimeEventType.fromWire(json['type'] as String?),
      ts: (json['ts'] as num?)?.toInt() ?? 0,
      data: rawData is Map
          ? rawData.map((k, v) => MapEntry(k.toString(), v))
          : const {},
    );
  }
}

/// Maintains a reconnecting WebSocket connection to `hihuu-backend`
/// (`/v1/realtime`) so Google Tasks & Google Calendar updates arrive in
/// realtime without polling from the mobile client.
class RealtimeSyncService {
  RealtimeSyncService({
    required String baseUrl,
    required Future<String?> Function() tokenProvider,
  })  : _baseUrl = baseUrl.trim(),
        _tokenProvider = tokenProvider;

  final String _baseUrl;
  final Future<String?> Function() _tokenProvider;

  final StreamController<RealtimeSyncEvent> _eventsController =
      StreamController<RealtimeSyncEvent>.broadcast();

  Stream<RealtimeSyncEvent> get events => _eventsController.stream;

  WebSocket? _socket;
  StreamSubscription<dynamic>? _socketSub;
  Timer? _pingTimer;
  Timer? _reconnectTimer;
  int _backoffSeconds = 2;
  bool _disposed = false;
  bool _running = false;
  bool _isConnected = false;

  bool get isConnected => _isConnected;

  static Uri buildWebSocketUri(String baseUrl) {
    final parsed = Uri.parse(baseUrl.trim());
    final scheme = parsed.scheme == 'https' ? 'wss' : 'ws';
    final basePath = parsed.path.endsWith('/')
        ? parsed.path.substring(0, parsed.path.length - 1)
        : parsed.path;
    return parsed.replace(
      scheme: scheme,
      path: '$basePath/v1/realtime',
      query: null,
      fragment: null,
    );
  }

  void start() {
    if (_disposed || _running || _baseUrl.isEmpty) return;
    _running = true;
    unawaited(_connect());
  }

  Future<void> stop() async {
    _running = false;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _closeSocket();
  }

  Future<void> dispose() async {
    _disposed = true;
    await stop();
    await _eventsController.close();
  }

  Future<void> _connect() async {
    if (_disposed || !_running) return;
    final token = await _tokenProvider();
    if (token == null || token.trim().isEmpty) {
      // Stop reconnecting when no backend session token is available; caller
      // should invoke start() again after sign-in.
      _running = false;
      _isConnected = false;
      return;
    }

    try {
      final uri = buildWebSocketUri(_baseUrl);
      final socket = await WebSocket.connect(
        uri.toString(),
        headers: {'Authorization': 'Bearer ${token.trim()}'},
      ).timeout(const Duration(seconds: 15));

      if (_disposed || !_running) {
        await socket.close();
        return;
      }

      _socket = socket;
      _isConnected = true;
      _backoffSeconds = 2;

      _pingTimer?.cancel();
      _pingTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (_socket != null && _socket!.readyState == WebSocket.open) {
          _socket!.add(jsonEncode({'type': 'ping'}));
        }
      });

      _socketSub = socket.listen(
        _handleMessage,
        onError: (_) => _handleDisconnect(),
        onDone: _handleDisconnect,
        cancelOnError: true,
      );
    } catch (e) {
      debugPrint('RealtimeSyncService connect failed: $e');
      _handleDisconnect();
    }
  }

  void _handleMessage(dynamic raw) {
    if (raw is! String) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        final event = RealtimeSyncEvent.fromJson(
          decoded.map((k, v) => MapEntry(k.toString(), v)),
        );
        if (!_eventsController.isClosed) {
          _eventsController.add(event);
        }
      }
    } catch (_) {
      // Ignore malformed frames.
    }
  }

  void _handleDisconnect() {
    _isConnected = false;
    unawaited(_closeSocket());
    if (_running && !_disposed) {
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    final delay = Duration(seconds: _backoffSeconds);
    _backoffSeconds = (_backoffSeconds * 2).clamp(2, 60);
    _reconnectTimer = Timer(delay, () {
      unawaited(_connect());
    });
  }

  Future<void> _closeSocket() async {
    _pingTimer?.cancel();
    _pingTimer = null;
    await _socketSub?.cancel();
    _socketSub = null;
    final ws = _socket;
    _socket = null;
    _isConnected = false;
    if (ws != null) {
      try {
        await ws.close();
      } catch (_) {
        // Ignore close errors.
      }
    }
  }
}
