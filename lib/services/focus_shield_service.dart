import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum FocusShieldMode {
  /// Block only the apps selected by the user.
  blacklist,

  /// Block all apps except essential system apps and those selected by the user.
  whitelist,
}

class InstalledAppInfo {
  const InstalledAppInfo({
    required this.packageName,
    required this.appName,
  });

  final String packageName;
  final String appName;
}

class FocusShieldPermissionStatus {
  const FocusShieldPermissionStatus({
    required this.usageStatsGranted,
    required this.overlayGranted,
  });

  static const FocusShieldPermissionStatus none = FocusShieldPermissionStatus(
    usageStatsGranted: false,
    overlayGranted: false,
  );

  final bool usageStatsGranted;
  final bool overlayGranted;

  bool get allGranted => usageStatsGranted && overlayGranted;
}

class FocusShieldConfig {
  const FocusShieldConfig({
    this.enabled = false,
    this.mode = FocusShieldMode.blacklist,
    this.packages = const {},
  });

  final bool enabled;
  final FocusShieldMode mode;
  final Set<String> packages;

  FocusShieldConfig copyWith({
    bool? enabled,
    FocusShieldMode? mode,
    Set<String>? packages,
  }) {
    return FocusShieldConfig(
      enabled: enabled ?? this.enabled,
      mode: mode ?? this.mode,
      packages: packages ?? this.packages,
    );
  }
}

/// Platform abstraction for Android UsageStats + Overlay app blocker.
abstract class FocusShieldBackend {
  Future<FocusShieldPermissionStatus> getPermissionStatus();
  Future<bool> openUsageStatsSettings();
  Future<bool> openOverlaySettings();
  Future<List<InstalledAppInfo>> getInstalledApps();
  Future<FocusShieldConfig> getConfig();
  Future<void> syncConfig(FocusShieldConfig config);
  Future<void> startShield({
    required DateTime endAt,
    String? taskTitle,
  });
  Future<void> stopShield();
  Future<bool> consumeEmergencyExit();
}

class MethodChannelFocusShieldBackend implements FocusShieldBackend {
  MethodChannelFocusShieldBackend({
    MethodChannel? channel,
  }) : _channel = channel ?? const MethodChannel(_channelName);

  static const String _channelName = 'com.perdidev.hihuu/focus_shield';
  final MethodChannel _channel;

  bool get _isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<FocusShieldPermissionStatus> getPermissionStatus() async {
    if (!_isSupported) return FocusShieldPermissionStatus.none;
    try {
      final result =
          await _channel.invokeMapMethod<String, dynamic>('getPermissionStatus');
      return FocusShieldPermissionStatus(
        usageStatsGranted: result?['usageStatsGranted'] == true,
        overlayGranted: result?['overlayGranted'] == true,
      );
    } on PlatformException {
      return FocusShieldPermissionStatus.none;
    } on MissingPluginException {
      return FocusShieldPermissionStatus.none;
    }
  }

  @override
  Future<bool> openUsageStatsSettings() async {
    if (!_isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('openUsageStatsSettings') ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> openOverlaySettings() async {
    if (!_isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('openOverlaySettings') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<List<InstalledAppInfo>> getInstalledApps() async {
    if (!_isSupported) return const [];
    try {
      final raw = await _channel.invokeListMethod<dynamic>('getInstalledApps');
      if (raw == null) return const [];
      final apps = <InstalledAppInfo>[];
      for (final item in raw) {
        if (item is Map) {
          final pkg = item['packageName']?.toString();
          final name = item['appName']?.toString();
          if (pkg != null && pkg.isNotEmpty) {
            apps.add(
              InstalledAppInfo(
                packageName: pkg,
                appName: (name != null && name.isNotEmpty) ? name : pkg,
              ),
            );
          }
        }
      }
      return apps;
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  @override
  Future<FocusShieldConfig> getConfig() async {
    if (!_isSupported) return const FocusShieldConfig();
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>('getConfig');
      final enabled = result?['enabled'] == true;
      final modeName = result?['mode']?.toString();
      final mode = modeName == FocusShieldMode.whitelist.name
          ? FocusShieldMode.whitelist
          : FocusShieldMode.blacklist;
      final rawPackages = result?['packages'];
      final packages = rawPackages is List
          ? rawPackages.map((e) => e.toString()).where((e) => e.isNotEmpty).toSet()
          : <String>{};
      return FocusShieldConfig(
        enabled: enabled,
        mode: mode,
        packages: packages,
      );
    } on PlatformException {
      return const FocusShieldConfig();
    } on MissingPluginException {
      return const FocusShieldConfig();
    }
  }

  @override
  Future<void> syncConfig(FocusShieldConfig config) async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('syncConfig', {
        'enabled': config.enabled,
        'mode': config.mode.name,
        'packages': config.packages.toList(),
      });
    } on PlatformException {
      // Ignore transient platform failures.
    } on MissingPluginException {
      // Ignore in tests or unsupported hosts.
    }
  }

  @override
  Future<void> startShield({
    required DateTime endAt,
    String? taskTitle,
  }) async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('startShield', {
        'endAtMillis': endAt.millisecondsSinceEpoch,
        'taskTitle': taskTitle,
      });
    } on PlatformException {
      // Ignore transient platform failures.
    } on MissingPluginException {
      // Ignore in tests or unsupported hosts.
    }
  }

  @override
  Future<void> stopShield() async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('stopShield');
    } on PlatformException {
      // Ignore transient platform failures.
    } on MissingPluginException {
      // Ignore in tests or unsupported hosts.
    }
  }

  @override
  Future<bool> consumeEmergencyExit() async {
    if (!_isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('consumeEmergencyExit') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

class FocusShieldService {
  FocusShieldService({
    FocusShieldBackend? backend,
  }) : _backend = backend ?? MethodChannelFocusShieldBackend();

  final FocusShieldBackend _backend;

  Future<FocusShieldPermissionStatus> getPermissionStatus() =>
      _backend.getPermissionStatus();

  Future<bool> openUsageStatsSettings() => _backend.openUsageStatsSettings();

  Future<bool> openOverlaySettings() => _backend.openOverlaySettings();

  Future<List<InstalledAppInfo>> getInstalledApps() =>
      _backend.getInstalledApps();

  Future<FocusShieldConfig> getConfig() => _backend.getConfig();

  Future<void> syncConfig(FocusShieldConfig config) =>
      _backend.syncConfig(config);

  Future<void> startShield({
    required DateTime endAt,
    String? taskTitle,
  }) =>
      _backend.startShield(endAt: endAt, taskTitle: taskTitle);

  Future<void> stopShield() => _backend.stopShield();

  Future<bool> consumeEmergencyExit() => _backend.consumeEmergencyExit();
}
