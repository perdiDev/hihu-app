import 'package:flutter_test/flutter_test.dart';
import 'package:gtask_widget/models/note_model.dart';
import 'package:gtask_widget/services/google_docs_export_service.dart';

void main() {
  group('GoogleDocsExportService.buildNoteHtml', () {
    test('escapes HTML special characters and formats checklist and tags', () {
      final now = DateTime(2026, 12, 19, 10, 0);
      final note = NoteModel(
        id: 'n1',
        title: 'Plan <Q1> & "Goals"',
        content: 'Line 1 with <tag>\n\nLine 2',
        checklist: const [
          NoteChecklistItem(id: 'c1', text: 'Ship v2', isDone: true),
          NoteChecklistItem(id: 'c2', text: 'Write docs', isDone: false),
        ],
        tags: const ['work', 'roadmap'],
        createdAt: now,
        updatedAt: now,
      );

      final html = GoogleDocsExportService.buildNoteHtml(note);

      expect(html, contains('<h1>Plan &lt;Q1&gt; &amp; &quot;Goals&quot;</h1>'));
      expect(html, contains('<p>Line 1 with &lt;tag&gt;</p>'));
      expect(html, contains('<p>&nbsp;</p>'));
      expect(html, contains('<p>Line 2</p>'));
      expect(html, contains('<h2>Checklist</h2>'));
      expect(html, contains('&#9745; <s><span style="color: #6b7280;">Ship v2</span></s>'));
      expect(html, contains('&#9744; Write docs'));
      expect(html, contains('#work  #roadmap'));
    });

    test('does not duplicate first line when title is empty', () {
      final now = DateTime(2026, 12, 19, 10, 0);
      final note = NoteModel(
        id: 'n2',
        content: 'Quick Idea\nExpand on this later',
        createdAt: now,
        updatedAt: now,
      );

      final html = GoogleDocsExportService.buildNoteHtml(note);

      expect(html, contains('<h1>Quick Idea</h1>'));
      expect(html, isNot(contains('<p>Quick Idea</p>')));
      expect(html, contains('<p>Expand on this later</p>'));
    });
  });
}
