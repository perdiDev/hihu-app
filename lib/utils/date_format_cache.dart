import 'package:intl/intl.dart';

/// Caches [DateFormat] instances keyed by `(pattern, locale)` to avoid
/// allocating new formatters on every widget `build()`.
abstract final class DateFormatCache {
  static final Map<String, DateFormat> _cache = {};

  static DateFormat get(String pattern, [String? locale]) {
    final key = locale == null ? pattern : '$pattern|$locale';
    return _cache.putIfAbsent(
      key,
      () => locale == null ? DateFormat(pattern) : DateFormat(pattern, locale),
    );
  }

  static String format(String pattern, DateTime date, [String? locale]) {
    return get(pattern, locale).format(date);
  }
}
