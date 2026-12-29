import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/journal_entry_model.dart';
import 'package:hihuu/models/journal_template_model.dart';
import 'package:hihuu/models/note_model.dart';
import 'package:hihuu/utils/link_and_tag_utils.dart';

void main() {
  group('JournalTemplateModel', () {
    test('defaultPresets contains the 4 expected reflection templates', () {
      final presets = JournalTemplateModel.defaultPresets();
      expect(presets.length, 4);
      expect(
        presets.map((t) => t.name).toList(),
        [
          'Refleksi Harian',
          'Refleksi Mingguan',
          'Refleksi Bulanan',
          'Refleksi Kerjaan',
        ],
      );
      for (final preset in presets) {
        expect(preset.isDefault, isTrue);
        expect(preset.sections, isNotEmpty);
      }
    });

    test('toMap/fromMap round-trips accurately', () {
      final now = DateTime(2026, 12, 29, 20, 0);
      final tpl = JournalTemplateModel(
        id: 'tpl_custom_1',
        name: 'Refleksi Custom',
        description: 'Deskripsi singkat',
        iconKey: 'spark',
        colorHex: '#10B981',
        sections: const [
          JournalPromptSection(
            id: 's1',
            title: 'Pertanyaan 1',
            hint: 'Hint 1',
          ),
        ],
        defaultTags: const ['refleksi', 'pribadi'],
        isDefault: false,
        sortOrder: 4,
        createdAt: now,
        updatedAt: now,
      );

      final restored = JournalTemplateModel.fromMap(tpl.toMap('user_1'));
      expect(restored.id, tpl.id);
      expect(restored.name, tpl.name);
      expect(restored.description, tpl.description);
      expect(restored.iconKey, tpl.iconKey);
      expect(restored.colorHex, tpl.colorHex);
      expect(restored.sections, tpl.sections);
      expect(restored.defaultTags, tpl.defaultTags);
      expect(restored.isDefault, isFalse);
      expect(restored.sortOrder, 4);
    });
  });

  group('JournalEntryModel', () {
    test('toMap/fromMap round-trips accurately', () {
      final now = DateTime(2026, 12, 29, 20, 30);
      final entry = JournalEntryModel(
        id: 'jrn_1',
        dateKey: '2026-12-29',
        templateId: 'tpl_daily_reflection',
        templateName: 'Refleksi Harian',
        title: 'Hari yang produktif',
        content: 'Catatan bebas [[note:n1|Ide Produk]]',
        sections: const [
          JournalSectionAnswer(
            id: 'daily_highlight',
            title: 'Apa hal paling berkesan hari ini?',
            answer: 'Fitur journal selesai!',
          ),
        ],
        mood: JournalMood.great,
        tags: const ['harian', 'syukur'],
        color: NoteColor.sage,
        isPinned: true,
        isLocked: false,
        isTrashed: false,
        createdAt: now,
        updatedAt: now,
      );

      final restored = JournalEntryModel.fromMap(entry.toMap('user_1'));
      expect(restored.id, entry.id);
      expect(restored.dateKey, '2026-12-29');
      expect(restored.templateId, entry.templateId);
      expect(restored.templateName, entry.templateName);
      expect(restored.title, entry.title);
      expect(restored.content, entry.content);
      expect(restored.sections, entry.sections);
      expect(restored.mood, JournalMood.great);
      expect(restored.tags, entry.tags);
      expect(restored.color, NoteColor.sage);
      expect(restored.isPinned, isTrue);
      expect(restored.isLocked, isFalse);
      expect(restored.isTrashed, isFalse);
    });

    test('LinkAndTagUtils extracts journal links alongside note and task', () {
      const text =
          'Lihat [[journal:j1|Refleksi]] dan [[note:n1|Catatan]] serta [[task:t1|Tugas]]';
      final links = LinkAndTagUtils.extractLinks(text);
      expect(links.length, 3);
      expect(links[0].type, 'journal');
      expect(links[0].id, 'j1');
      expect(links[0].title, 'Refleksi');
      expect(links[1].type, 'note');
      expect(links[2].type, 'task');
    });
  });
}
