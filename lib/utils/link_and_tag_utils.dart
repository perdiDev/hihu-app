import 'package:flutter/foundation.dart';

@immutable
class EntityLink {
  const EntityLink({
    required this.type,
    required this.id,
    required this.title,
  });

  /// Either `'task'` or `'note'`.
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
      RegExp(r'\[\[(task|note):([^\]|]+)\|([^\]]+)\]\]');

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

  static String appendLink(String existingText, EntityLink link) {
    final markup = link.toMarkup();
    if (existingText.contains('[[${link.type}:${link.id}|')) {
      return existingText;
    }
    final trimmed = existingText.trimRight();
    if (trimmed.isEmpty) return markup;
    return '$trimmed\n$markup';
  }
}
