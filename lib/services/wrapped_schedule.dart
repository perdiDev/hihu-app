import 'package:shared_preferences/shared_preferences.dart';
import '../models/wrapped_stats.dart';
import '../utils/week_utils.dart';
import 'wrapped_service.dart';

/// Represents a scheduled Hihuu Wrapped recap banner that is currently active.
class WrappedBannerEntry {
  const WrappedBannerEntry({
    required this.period,
    required this.anchor,
    required this.periodKey,
  });

  final WrappedPeriod period;

  /// Anchor date passed to [WrappedScreen] / [WrappedService.buildStats].
  final DateTime anchor;

  /// Stable identifier for this recap period (used for seen/unread tracking).
  final String periodKey;
}

/// Centralizes visibility timing, period anchor selection, and seen-state
/// persistence for Hihuu Wrapped banners on the Dashboard.
class WrappedSchedule {
  const WrappedSchedule._();

  static const String _prefsKeyPrefix = 'wrapped_seen_';

  /// Returns active Wrapped banner entries for [now].
  ///
  /// - **Weekly**: visible on Sunday and Monday.
  ///   - On Sunday, anchors to the current week (Mon–Sun ending today).
  ///   - On Monday, anchors to the previous week (Mon–Sun that just ended).
  ///   Both days share the same [WrappedBannerEntry.periodKey].
  /// - **Monthly**: visible on the last 2 days of the month (end of month).
  ///   Anchors to the current month (1st through last day of month).
  ///
  /// Returned as separate entries (monthly first when both are active, or
  /// weekly then monthly — both render as distinct cards).
  static List<WrappedBannerEntry> activeEntries(DateTime now) {
    final today = dateOnly(now);
    final entries = <WrappedBannerEntry>[];

    // Weekly recap: Sunday (end of week) and Monday (start of next week).
    if (today.weekday == DateTime.sunday || today.weekday == DateTime.monday) {
      final weeklyAnchor = today.weekday == DateTime.monday
          ? today.subtract(const Duration(days: 1))
          : today;
      final bounds = WrappedService.periodBounds(
        period: WrappedPeriod.weekly,
        anchor: weeklyAnchor,
      );
      entries.add(
        WrappedBannerEntry(
          period: WrappedPeriod.weekly,
          anchor: weeklyAnchor,
          periodKey: 'weekly_${_formatDateKey(bounds.start)}',
        ),
      );
    }

    // Monthly recap: last 2 days of the month (e.g. 30–31, 29–30, 27–28 Feb).
    final daysInMonth = DateTime(today.year, today.month + 1, 0).day;
    if (today.day >= daysInMonth - 1) {
      final monthlyAnchor = DateTime(today.year, today.month, 1);
      final monthKey =
          '${monthlyAnchor.year}-${monthlyAnchor.month.toString().padLeft(2, '0')}';
      entries.add(
        WrappedBannerEntry(
          period: WrappedPeriod.monthly,
          anchor: monthlyAnchor,
          periodKey: 'monthly_$monthKey',
        ),
      );
    }

    return entries;
  }

  /// Storage key scoped to [userId] (when available) so accounts on the same
  /// device track read state independently.
  static String prefsKey({
    required String periodKey,
    String? userId,
  }) {
    final scope = (userId != null && userId.isNotEmpty) ? '${userId}_' : '';
    return '$_prefsKeyPrefix$scope$periodKey';
  }

  /// Loads the subset of [entries] that have already been opened/seen.
  static Future<Set<String>> loadSeenPeriodKeys(
    List<WrappedBannerEntry> entries, {
    String? userId,
    SharedPreferences? prefs,
  }) async {
    if (entries.isEmpty) return const <String>{};
    final store = prefs ?? await SharedPreferences.getInstance();
    final seen = <String>{};
    for (final entry in entries) {
      final key = prefsKey(periodKey: entry.periodKey, userId: userId);
      if (store.getBool(key) == true) {
        seen.add(entry.periodKey);
      }
    }
    return seen;
  }

  /// Persists that [periodKey] has been opened/seen.
  static Future<void> markSeen(
    String periodKey, {
    String? userId,
    SharedPreferences? prefs,
  }) async {
    final store = prefs ?? await SharedPreferences.getInstance();
    final key = prefsKey(periodKey: periodKey, userId: userId);
    await store.setBool(key, true);
  }

  /// Returns the first unseen entry from [entries] (prioritizing monthly if
  /// both weekly and monthly are unseen), or null if all have been seen.
  static WrappedBannerEntry? firstUnseenEntry(
    List<WrappedBannerEntry> entries,
    Set<String> seenPeriodKeys,
  ) {
    for (final entry in entries) {
      if (entry.period == WrappedPeriod.monthly &&
          !seenPeriodKeys.contains(entry.periodKey)) {
        return entry;
      }
    }
    for (final entry in entries) {
      if (!seenPeriodKeys.contains(entry.periodKey)) {
        return entry;
      }
    }
    return null;
  }

  static String _formatDateKey(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }
}
