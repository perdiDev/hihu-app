import 'package:flutter/foundation.dart';

@immutable
class EntityLink {
  const EntityLink({
    required this.type,
    required this.id,
    required this.title,
  });

  /// One of `'task'`, `'note'`, or `'journal'`.
  final String type;
  final String id;
  final String title;

  String toMarkup() => '[[$type:$id|${title.replaceAll(']', '')}]]';
}

/// Utilities for cross-list `#tags` and bidirectional `[[task:id|title]]` /
/// `[[note:id|title]]` links stored directly in plain text fields so they
/// survive Google Tasks sync without extra backend schema.
class LinkAndTagUtils {
  LinkAndTagUtils._();

  static final RegExp _tagRegex = RegExp(r'(?:^|\s)#([a-zA-Z0-9_-]{1,32})');
  static final RegExp _linkRegex =
      RegExp(r'\[\[(task|note|journal):([^\]|]+)\|([^\]]+)\]\]');
  static final RegExp _urlRegex = RegExp(
    r'https?://[^\s<>()\[\]{}"]+',
    caseSensitive: false,
  );

  static List<String> extractTags(String text) {
    final seen = <String>{};
    final result = <String>[];
    for (final m in _tagRegex.allMatches(text)) {
      final tag = m.group(1)!.toLowerCase();
      if (seen.add(tag)) {
        result.add(tag);
      }
    }
    return result;
  }

  static List<EntityLink> extractLinks(String text) {
    return _linkRegex.allMatches(text).map((m) {
      return EntityLink(
        type: m.group(1)!,
        id: m.group(2)!,
        title: m.group(3)!,
      );
    }).toList();
  }

  static List<String> extractUrls(String text) {
    final seen = <String>{};
    final result = <String>[];
    for (final m in _urlRegex.allMatches(text)) {
      var raw = m.group(0)!;
      while (raw.isNotEmpty && '.,;:!?'.contains(raw[raw.length - 1])) {
        raw = raw.substring(0, raw.length - 1);
      }
      if (raw.isEmpty) continue;
      final uri = Uri.tryParse(raw);
      if (uri == null || uri.host.isEmpty) continue;
      if (seen.add(raw)) {
        result.add(raw);
      }
    }
    return result;
  }

  static String shortUrlLabel(String rawUrl) {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || uri.host.isEmpty) return rawUrl;
    final host = uri.host.replaceFirst(RegExp(r'^www\.'), '');
    if (uri.path.isEmpty || uri.path == '/') return host;
    final path = uri.path.length > 18 ? '${uri.path.substring(0, 18)}…' : uri.path;
    return '$host$path';
  }

  static String stripLinks(String text) {
    return text
        .replaceAll(_linkRegex, '')
        .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  static String appendLink(String existingText, EntityLink link) {
    final markup = link.toMarkup();
    if (existingText.contains('[[${link.type}:${link.id}|')) {
      return existingText;
    }
    final trimmed = existingText.trimRight();
    if (trimmed.isEmpty) return markup;
    return '$trimmed\n$markup';
  }

  static String removeLink(String existingText, EntityLink link) {
    final pattern = RegExp(
      '\\[\\[${RegExp.escape(link.type)}:${RegExp.escape(link.id)}\\|[^\\]]+\\]\\]',
    );
    return existingText
        .replaceAll(pattern, '')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }
}
