import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/utils/link_and_tag_utils.dart';

void main() {
  group('LinkAndTagUtils', () {
    test('extractTags returns deduplicated lowercase tags', () {
      expect(
        LinkAndTagUtils.extractTags('Review #Work plan #urgent #work #dev_1'),
        ['work', 'urgent', 'dev_1'],
      );
    });

    test('extractLinks and appendLink manage bidirectional markup', () {
      const link = EntityLink(type: 'note', id: 'n1', title: 'Meeting Notes');
      final appended = LinkAndTagUtils.appendLink('Prepare slides', link);
      expect(appended, 'Prepare slides\n[[note:n1|Meeting Notes]]');

      // Appending duplicate link is a no-op.
      expect(LinkAndTagUtils.appendLink(appended, link), appended);

      final links = LinkAndTagUtils.extractLinks(appended);
      expect(links.length, 1);
      expect(links.first.type, 'note');
      expect(links.first.id, 'n1');
      expect(links.first.title, 'Meeting Notes');
    });

    test('removeLink removes only the targeted link markup', () {
      const linkA = EntityLink(type: 'note', id: 'n1', title: 'Note A');
      const linkB = EntityLink(type: 'task', id: 't2', title: 'Task B');
      final text = 'Hello\n${linkA.toMarkup()}\n${linkB.toMarkup()}';

      final updated = LinkAndTagUtils.removeLink(text, linkA);
      expect(updated, contains('Hello'));
      expect(updated, isNot(contains('note:n1')));
      expect(updated, contains('task:t2'));
    });

    test('stripLinks removes markup and cleans whitespace', () {
      const text = 'Call client [[note:n1|Agenda]] tomorrow';
      expect(LinkAndTagUtils.stripLinks(text), 'Call client tomorrow');
    });

    test('extractUrls finds http/https URLs and trims trailing punctuation', () {
      const text =
          'Join https://meet.google.com/abc-defg-hij, or check http://www.example.com/docs/intro. Repeat https://meet.google.com/abc-defg-hij.';
      expect(
        LinkAndTagUtils.extractUrls(text),
        [
          'https://meet.google.com/abc-defg-hij',
          'http://www.example.com/docs/intro',
        ],
      );
    });

    test('shortUrlLabel strips www and truncates long paths', () {
      expect(
        LinkAndTagUtils.shortUrlLabel('https://www.example.com/'),
        'example.com',
      );
      expect(
        LinkAndTagUtils.shortUrlLabel(
          'https://docs.google.com/document/d/1234567890abcdef',
        ),
        'docs.google.com/document/d/123456…',
      );
    });
  });
}
