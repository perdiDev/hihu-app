import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hihuu/utils/markdown_text_controller.dart';

void main() {
  const baseStyle = TextStyle(
    fontSize: 15,
    color: Color(0xFF111111),
  );
  const theme = MarkdownSpanTheme(
    markerColor: Color(0x88888888),
    codeBackgroundColor: Color(0x11000000),
    headingColor: Color(0xFF000000),
    linkColor: Color(0xFF2266CC),
  );

  List<TextSpan> flatten(TextSpan root) {
    final result = <TextSpan>[];
    void visit(InlineSpan span) {
      if (span is TextSpan) {
        if ((span.text ?? '').isNotEmpty) {
          result.add(span);
        }
        if (span.children != null) {
          for (final child in span.children!) {
            visit(child);
          }
        }
      }
    }

    visit(root);
    return result;
  }

  TextSpan? findSpan(TextSpan root, String exactText) {
    for (final span in flatten(root)) {
      if (span.text == exactText) return span;
    }
    return null;
  }

  group('buildMarkdownEditorSpan', () {
    test('always preserves exact plain-text string length', () {
      const samples = [
        '',
        'Plain text only',
        '**bold** and *italic* and ***both***',
        '# Title\n## Subtitle\n### Section\nBody with `code` and ~~strike~~',
        'snake_case_name stays normal, _italic_ works',
        'Check [[note:abc123|Project Plan]] and **nested *style***',
        'Unclosed **bold and *italic markers',
        'Code ignores `*stars*` and `**bold**`',
      ];

      for (final sample in samples) {
        final span = buildMarkdownEditorSpan(
          text: sample,
          baseStyle: baseStyle,
          theme: theme,
        );
        expect(span.toPlainText(), sample);
      }
    });

    test('applies bold, italic, code, strikethrough, and heading styles', () {
      const input = '# Heading\n'
          'Here is **bold**, *italic*, `code`, ~~gone~~, and [[note:1|My Note]].';
      final span = buildMarkdownEditorSpan(
        text: input,
        baseStyle: baseStyle,
        theme: theme,
      );

      final heading = findSpan(span, 'Heading');
      expect(heading?.style?.fontWeight, FontWeight.w700);
      expect(heading!.style!.fontSize!, greaterThan(baseStyle.fontSize!));

      final headingMarker = findSpan(span, '# ');
      expect(headingMarker?.style?.color, theme.markerColor);

      final bold = findSpan(span, 'bold');
      expect(bold?.style?.fontWeight, FontWeight.w700);

      final italic = findSpan(span, 'italic');
      expect(italic?.style?.fontStyle, FontStyle.italic);

      final code = findSpan(span, 'code');
      expect(code?.style?.fontFamily, 'monospace');
      expect(code?.style?.backgroundColor, theme.codeBackgroundColor);

      final strike = findSpan(span, 'gone');
      expect(strike?.style?.decoration, TextDecoration.lineThrough);

      final link = findSpan(span, 'note:1|My Note');
      expect(link?.style?.color, theme.linkColor);
    });

    test('does not treat snake_case as italic', () {
      const input = 'my_variable_name';
      final span = buildMarkdownEditorSpan(
        text: input,
        baseStyle: baseStyle,
        theme: theme,
      );
      final flat = flatten(span);
      expect(flat.length, 1);
      expect(flat.first.style?.fontStyle, isNot(FontStyle.italic));
    });

    test('preserves composing underline range without changing text', () {
      const input = 'Halo **dunia**!';
      final span = buildMarkdownEditorSpan(
        text: input,
        baseStyle: baseStyle,
        theme: theme,
        composingRange: const TextRange(start: 7, end: 12),
      );
      expect(span.toPlainText(), input);
      final composingSpan = findSpan(span, 'dunia');
      expect(composingSpan?.style?.fontWeight, FontWeight.w700);
      expect(composingSpan?.style?.decoration, TextDecoration.underline);
    });
  });

  group('buildMarkdownPreviewSpan', () {
    test('strips markers while preserving visual styling', () {
      const input = '# Plan\n**Bold** *italic* `code` [[note:42|Ref]]';
      final span = buildMarkdownPreviewSpan(
        text: input,
        baseStyle: baseStyle,
        theme: theme,
      );

      expect(span.toPlainText(), 'Plan\nBold italic code Ref');
      expect(findSpan(span, 'Bold')?.style?.fontWeight, FontWeight.w700);
      expect(findSpan(span, 'italic')?.style?.fontStyle, FontStyle.italic);
      expect(findSpan(span, 'code')?.style?.fontFamily, 'monospace');
      expect(findSpan(span, 'Ref')?.style?.color, theme.linkColor);
    });

    test('stripMarkdown removes syntax cleanly and leaves plain text intact', () {
      expect(
        stripMarkdown('# Title\n**bold** and *italic* `x = 1` my_var'),
        'Title\nbold and italic x = 1 my_var',
      );
    });
  });

  group('toggleMarkdownInline', () {
    test('inserts markers and centers cursor when selection is collapsed', () {
      const value = TextEditingValue(
        text: 'Hello ',
        selection: TextSelection.collapsed(offset: 6),
      );
      final next = toggleMarkdownInline(value, '**', '**');
      expect(next.text, 'Hello ****');
      expect(next.selection, const TextSelection.collapsed(offset: 8));
    });

    test('wraps and unwraps selected text cleanly', () {
      const initial = TextEditingValue(
        text: 'Hello world',
        selection: TextSelection(baseOffset: 6, extentOffset: 11),
      );
      final wrapped = toggleMarkdownInline(initial, '**', '**');
      expect(wrapped.text, 'Hello **world**');
      expect(wrapped.selection.textInside(wrapped.text), 'world');

      final unwrapped = toggleMarkdownInline(wrapped, '**', '**');
      expect(unwrapped.text, 'Hello world');
      expect(unwrapped.selection.textInside(unwrapped.text), 'world');
    });
  });

  group('toggleMarkdownHeading', () {
    test('toggles heading prefix at current line start', () {
      const initial = TextEditingValue(
        text: 'First\nSecond line',
        selection: TextSelection.collapsed(offset: 10),
      );
      final added = toggleMarkdownHeading(initial);
      expect(added.text, 'First\n# Second line');
      expect(added.selection, const TextSelection.collapsed(offset: 12));

      final removed = toggleMarkdownHeading(added);
      expect(removed.text, 'First\nSecond line');
      expect(removed.selection, const TextSelection.collapsed(offset: 10));
    });
  });
}
