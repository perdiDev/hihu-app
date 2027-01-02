import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Lightweight singleton tracking device network interface connectivity using
/// `connectivity_plus` so sync/refresh calls can short-circuit instantaneously
/// when offline instead of spinning until an HTTP timeout.
class ConnectivityService {
  ConnectivityService({
    Connectivity? connectivity,
  }) : _connectivity = connectivity ?? Connectivity();

  static final ConnectivityService instance = ConnectivityService();

  final Connectivity _connectivity;
  final ValueNotifier<bool> _isOnline = ValueNotifier<bool>(true);
  final StreamController<bool> _statusController =
      StreamController<bool>.broadcast();

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _initialized = false;

  ValueListenable<bool> get isOnlineListenable => _isOnline;
  bool get isOnline => _isOnline.value;
  bool get isOffline => !_isOnline.value;

  /// Broadcasts whenever the online/offline state actually changes.
  Stream<bool> get onStatusChanged => _statusController.stream;

  /// Pure helper mapping `connectivity_plus` results to a boolean online state.
  static bool hasNetworkResult(List<ConnectivityResult> results) {
    if (results.isEmpty) return false;
    return results.any((r) => r != ConnectivityResult.none);
  }

  /// Starts listening to platform connectivity changes and performs an initial
  /// synchronous-feeling check. Safe to call multiple times.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    _subscription = _connectivity.onConnectivityChanged.listen(
      _applyResults,
      onError: (_) {
        // Keep last known state on transient platform channel errors.
      },
    );

    await checkOnline();
  }

  /// Queries the platform for current connectivity and updates listeners.
  Future<bool> checkOnline() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _applyResults(results);
    } catch (_) {
      // Fail open on platforms/tests where the plugin channel is unavailable.
    }
    return _isOnline.value;
  }

  void _applyResults(List<ConnectivityResult> results) {
    final online = hasNetworkResult(results);
    if (_isOnline.value == online) return;
    _isOnline.value = online;
    if (!_statusController.isClosed) {
      _statusController.add(online);
    }
  }

  /// Visible for unit tests to simulate connectivity transitions without a
  /// platform channel.
  @visibleForTesting
  void setOnlineForTest(bool online) {
    if (_isOnline.value == online) return;
    _isOnline.value = online;
    if (!_statusController.isClosed) {
      _statusController.add(online);
    }
  }

  void dispose() {
    unawaited(_subscription?.cancel());
    _subscription = null;
    _initialized = false;
    unawaited(_statusController.close());
    _isOnline.dispose();
  }
}
