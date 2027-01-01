import 'dart:convert';

/// Global tactile strength scaling applied on top of each category's pattern.
enum HapticIntensity {
  light,
  medium,
  heavy;

  String get id => name;

  static HapticIntensity fromId(String? id) {
    for (final value in HapticIntensity.values) {
      if (value.id == id) return value;
    }
    return HapticIntensity.medium;
  }
}

/// Distinct semantic categories of haptic feedback used across the app.
enum HapticCategory {
  navigation,
  selection,
  completion,
  action,
  warning,
  game;

  String get id => name;

  /// Sensible out-of-the-box tactile pattern for each category.
  HapticPattern get defaultPattern {
    switch (this) {
      case HapticCategory.navigation:
        return HapticPattern.swipe;
      case HapticCategory.selection:
        return HapticPattern.selectionClick;
      case HapticCategory.completion:
        return HapticPattern.success;
      case HapticCategory.action:
        return HapticPattern.lightImpact;
      case HapticCategory.warning:
        return HapticPattern.error;
      case HapticCategory.game:
        return HapticPattern.mediumImpact;
    }
  }

  static HapticCategory? fromId(String? id) {
    for (final value in HapticCategory.values) {
      if (value.id == id) return value;
    }
    return null;
  }
}

/// Concrete tactile patterns users can assign to any [HapticCategory] and preview.
enum HapticPattern {
  none,
  swipe,
  selectionClick,
  lightImpact,
  mediumImpact,
  heavyImpact,
  vibrate,
  doubleTap,
  success,
  warning,
  error;

  String get id => name;

  static HapticPattern fromId(String? id, {HapticPattern fallback = HapticPattern.selectionClick}) {
    for (final value in HapticPattern.values) {
      if (value.id == id) return value;
    }
    return fallback;
  }
}

/// Immutable user preferences for haptic feedback.
class HapticSettings {
  const HapticSettings({
    this.enabled = true,
    this.vibrationEnabled = true,
    this.soundEnabled = true,
    this.intensity = HapticIntensity.medium,
    required this.patterns,
  });

  factory HapticSettings.defaults() {
    return HapticSettings(
      enabled: true,
      vibrationEnabled: true,
      soundEnabled: true,
      intensity: HapticIntensity.medium,
      patterns: {
        for (final category in HapticCategory.values)
          category: category.defaultPattern,
      },
    );
  }

  final bool enabled;
  final bool vibrationEnabled;
  final bool soundEnabled;
  final HapticIntensity intensity;
  final Map<HapticCategory, HapticPattern> patterns;

  HapticPattern patternFor(HapticCategory category) {
    return patterns[category] ?? category.defaultPattern;
  }

  HapticSettings copyWith({
    bool? enabled,
    bool? vibrationEnabled,
    bool? soundEnabled,
    HapticIntensity? intensity,
    Map<HapticCategory, HapticPattern>? patterns,
  }) {
    return HapticSettings(
      enabled: enabled ?? this.enabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      intensity: intensity ?? this.intensity,
      patterns: patterns ?? Map<HapticCategory, HapticPattern>.from(this.patterns),
    );
  }

  HapticSettings withPattern(HapticCategory category, HapticPattern pattern) {
    final next = Map<HapticCategory, HapticPattern>.from(patterns);
    next[category] = pattern;
    return copyWith(patterns: next);
  }

  bool get isDefault {
    if (!enabled ||
        !vibrationEnabled ||
        !soundEnabled ||
        intensity != HapticIntensity.medium) {
      return false;
    }
    for (final category in HapticCategory.values) {
      if (patternFor(category) != category.defaultPattern) return false;
    }
    return true;
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'vibrationEnabled': vibrationEnabled,
      'soundEnabled': soundEnabled,
      'intensity': intensity.id,
      'patterns': {
        for (final entry in patterns.entries) entry.key.id: entry.value.id,
      },
    };
  }

  String encode() => jsonEncode(toJson());

  factory HapticSettings.fromJson(Map<String, dynamic> json) {
    final defaults = HapticSettings.defaults();
    final enabled = json['enabled'] is bool ? json['enabled'] as bool : defaults.enabled;
    final vibrationEnabled = json['vibrationEnabled'] is bool
        ? json['vibrationEnabled'] as bool
        : defaults.vibrationEnabled;
    final soundEnabled = json['soundEnabled'] is bool
        ? json['soundEnabled'] as bool
        : defaults.soundEnabled;
    final intensity = HapticIntensity.fromId(json['intensity'] as String?);
    final rawPatterns = json['patterns'];
    final nextPatterns = Map<HapticCategory, HapticPattern>.from(defaults.patterns);
    if (rawPatterns is Map) {
      for (final entry in rawPatterns.entries) {
        final category = HapticCategory.fromId(entry.key?.toString());
        if (category == null) continue;
        nextPatterns[category] = HapticPattern.fromId(
          entry.value?.toString(),
          fallback: category.defaultPattern,
        );
      }
    }
    return HapticSettings(
      enabled: enabled,
      vibrationEnabled: vibrationEnabled,
      soundEnabled: soundEnabled,
      intensity: intensity,
      patterns: nextPatterns,
    );
  }

  factory HapticSettings.decode(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return HapticSettings.fromJson(decoded);
      }
      if (decoded is Map) {
        return HapticSettings.fromJson(
          decoded.map((k, v) => MapEntry(k.toString(), v)),
        );
      }
    } catch (_) {
      // Fall back to defaults on corrupted preferences.
    }
    return HapticSettings.defaults();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! HapticSettings) return false;
    if (enabled != other.enabled ||
        vibrationEnabled != other.vibrationEnabled ||
        soundEnabled != other.soundEnabled ||
        intensity != other.intensity) {
      return false;
    }
    for (final category in HapticCategory.values) {
      if (patternFor(category) != other.patternFor(category)) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
        enabled,
        vibrationEnabled,
        soundEnabled,
        intensity,
        Object.hashAll(
          HapticCategory.values.map((c) => Object.hash(c, patternFor(c))),
        ),
      );
}
