import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/note_model.dart';

void main() {
  group('NoteModel', () {
    test('round-trips through toMap and fromMap with checklist and tags', () {
      final created = DateTime(2026, 12, 19, 9, 0);
      final updated = DateTime(2026, 12, 19, 14, 30);

      final note = NoteModel(
        id: 'note_1',
        title: 'Sprint Notes',
        content: 'Discuss offline caching and notes rollout.',
        checklist: const [
          NoteChecklistItem(id: 'c1', text: 'Verify migration', isDone: true),
          NoteChecklistItem(id: 'c2', text: 'Polish UI', isDone: false),
        ],
        tags: const ['work', 'flutter'],
        color: NoteColor.sage,
        isPinned: true,
        isArchived: false,
        isTrashed: false,
        createdAt: created,
        updatedAt: updated,
      );

      final map = note.toMap('user-42');
      final restored = NoteModel.fromMap(map);

      expect(restored.id, 'note_1');
      expect(restored.title, 'Sprint Notes');
      expect(restored.content, 'Discuss offline caching and notes rollout.');
      expect(restored.checklist.length, 2);
      expect(restored.checklist.first.isDone, isTrue);
      expect(restored.checklist.last.text, 'Polish UI');
      expect(restored.tags, ['work', 'flutter']);
      expect(restored.color, NoteColor.sage);
      expect(restored.isPinned, isTrue);
      expect(restored.isArchived, isFalse);
      expect(restored.isTrashed, isFalse);
      expect(restored.createdAt, created);
      expect(restored.updatedAt, updated);
    });

    test('computes displayTitle, previewText, wordCount, and checklist counts', () {
      final now = DateTime(2026, 12, 19, 10, 0);

      final bodyOnly = NoteModel(
        id: 'n2',
        content: 'First line title\nSecond line details here',
        checklist: const [
          NoteChecklistItem(id: 'a', text: 'One item', isDone: true),
          NoteChecklistItem(id: 'b', text: 'Two item', isDone: false),
        ],
        createdAt: now,
        updatedAt: now,
      );

      expect(bodyOnly.displayTitle, 'First line title');
      expect(bodyOnly.previewText, 'Second line details here');
      expect(bodyOnly.checklistCompletedCount, 1);
      expect(bodyOnly.checklistTotalCount, 2);
      expect(bodyOnly.wordCount, 11);
      expect(bodyOnly.isEmpty, isFalse);
    });

    test('treats blank note with no content or checklist text as empty', () {
      final now = DateTime(2026, 12, 19, 10, 0);
      final empty = NoteModel(
        id: 'n3',
        title: '   ',
        content: '\n  ',
        checklist: const [NoteChecklistItem(id: 'c1', text: '  ')],
        createdAt: now,
        updatedAt: now,
      );

      expect(empty.isEmpty, isTrue);
      expect(empty.displayTitle, 'Checklist');
      expect(empty.wordCount, 0);
    });

    test('formats plain text with checklist and hashtags', () {
      final now = DateTime(2026, 12, 19, 10, 0);
      final note = NoteModel(
        id: 'n4',
        title: 'Groceries',
        content: 'Weekend market',
        checklist: const [
          NoteChecklistItem(id: 'c1', text: 'Coffee', isDone: true),
          NoteChecklistItem(id: 'c2', text: 'Milk', isDone: false),
        ],
        tags: const ['home'],
        createdAt: now,
        updatedAt: now,
      );

      expect(
        note.toPlainText(),
        'Groceries\n\nWeekend market\n\n[x] Coffee\n[ ] Milk\n\n#home',
      );
    });

    test('exports Markdown and strips Markdown syntax in plain text', () {
      final now = DateTime(2026, 12, 19, 10, 0);
      final note = NoteModel(
        id: 'n5',
        title: 'Release Plan',
        content: '## Goals\nShip **fast** with *clean* `code` and [[note:1|Spec]]',
        checklist: const [
          NoteChecklistItem(id: 'c1', text: 'Write **tests**', isDone: true),
          NoteChecklistItem(id: 'c2', text: 'Build APK', isDone: false),
        ],
        tags: const ['release'],
        createdAt: now,
        updatedAt: now,
      );

      expect(
        note.toMarkdown(),
        '# Release Plan\n\n'
        '## Goals\nShip **fast** with *clean* `code` and [[note:1|Spec]]\n\n'
        '- [x] Write **tests**\n- [ ] Build APK\n\n'
        '#release',
      );
      expect(
        note.toPlainText(),
        'Release Plan\n\n'
        'Goals\nShip fast with clean code and Spec\n\n'
        '[x] Write tests\n[ ] Build APK\n\n'
        '#release',
      );
    });

    test('NoteColor handles unknown values gracefully', () {
      expect(NoteColor.fromName('unknown_color'), NoteColor.none);
      expect(NoteColor.fromName(null), NoteColor.none);
      expect(NoteColor.fromName('lavender'), NoteColor.lavender);
      expect(NoteColor.none.surfaceTint(isDark: false), isNull);
      expect(NoteColor.sand.surfaceTint(isDark: false), isNotNull);
      expect(NoteColor.sand.surfaceTint(isDark: true), isNotNull);
    });
  });
}
