import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Visual styling options used when rendering live Markdown spans.
@immutable
class MarkdownSpanTheme {
  const MarkdownSpanTheme({
    required this.markerColor,
    required this.codeBackgroundColor,
    this.headingColor,
    this.linkColor,
  });

  final Color markerColor;
  final Color codeBackgroundColor;
  final Color? headingColor;
  final Color? linkColor;

  factory MarkdownSpanTheme.fromPalette(AppPalette palette) {
    return MarkdownSpanTheme(
      markerColor: palette.textMuted.withValues(alpha: palette.isDark ? 0.52 : 0.48),
      codeBackgroundColor: palette.textPrimary.withValues(alpha: palette.isDark ? 0.12 : 0.07),
      headingColor: palette.textPrimary,
      linkColor: palette.accent,
    );
  }
}

/// A `TextEditingController` that applies live Markdown styling directly in
/// the editor without altering the underlying plain-text string length.
///
/// Keeping every syntax marker character in the span ensures cursor offsets,
/// selections, and IME composing ranges always stay accurate.
class MarkdownTextEditingController extends TextEditingController {
  MarkdownTextEditingController({super.text});

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final palette = context.palette;
    final theme = MarkdownSpanTheme.fromPalette(palette);
    final baseStyle = style ?? DefaultTextStyle.of(context).style;
    final composing = withComposing &&
            !value.composing.isCollapsed &&
            value.isComposingRangeValid
        ? value.composing
        : null;

    return buildMarkdownEditorSpan(
      text: value.text,
      baseStyle: baseStyle,
      theme: theme,
      composingRange: composing,
    );
  }
}

/// Toggles an inline Markdown wrapper (e.g., `**` / `**`, `*` / `*`, `` ` `` / `` ` ``)
/// around the current selection, returning the updated [TextEditingValue].
///
/// If the selection is already wrapped by [prefix]/[suffix] (either inside or
/// immediately outside the selection), the markers are removed instead.
TextEditingValue toggleMarkdownInline(
  TextEditingValue value,
  String prefix,
  String suffix,
) {
  final text = value.text;
  final sel = value.selection;
  final start = sel.isValid ? sel.start : text.length;
  final end = sel.isValid ? sel.end : text.length;
  final selected = text.substring(start, end);

  // Case 1: markers are already just outside the selection.
  final hasOuterPrefix = start >= prefix.length &&
      text.substring(start - prefix.length, start) == prefix;
  final hasOuterSuffix = end + suffix.length <= text.length &&
      text.substring(end, end + suffix.length) == suffix;
  if (hasOuterPrefix && hasOuterSuffix) {
    final nextText = text.replaceRange(end, end + suffix.length, '').replaceRange(
          start - prefix.length,
          start,
          '',
        );
    return TextEditingValue(
      text: nextText,
      selection: TextSelection(
        baseOffset: start - prefix.length,
        extentOffset: end - prefix.length,
      ),
    );
  }

  // Case 2: markers are included inside the selection.
  if (selected.length >= prefix.length + suffix.length &&
      selected.startsWith(prefix) &&
      selected.endsWith(suffix)) {
    final unwrapped = selected.substring(
      prefix.length,
      selected.length - suffix.length,
    );
    final nextText = text.replaceRange(start, end, unwrapped);
    return TextEditingValue(
      text: nextText,
      selection: TextSelection(
        baseOffset: start,
        extentOffset: start + unwrapped.length,
      ),
    );
  }

  // Case 3: wrap the selection (or insert empty markers and place cursor inside).
  final replacement = '$prefix$selected$suffix';
  final nextText = text.replaceRange(start, end, replacement);
  final nextSelection = selected.isEmpty
      ? TextSelection.collapsed(offset: start + prefix.length)
      : TextSelection(
          baseOffset: start + prefix.length,
          extentOffset: start + prefix.length + selected.length,
        );
  return TextEditingValue(
    text: nextText,
    selection: nextSelection,
  );
}

/// Toggles a `# ` heading prefix at the start of the current line.
TextEditingValue toggleMarkdownHeading(TextEditingValue value) {
  final text = value.text;
  final sel = value.selection;
  final cursor = sel.isValid ? sel.start : text.length;
  final lineStart = cursor == 0 ? 0 : text.lastIndexOf('\n', cursor - 1) + 1;
  final lineEndRaw = text.indexOf('\n', cursor);
  final lineEnd = lineEndRaw == -1 ? text.length : lineEndRaw;
  final line = text.substring(lineStart, lineEnd);

  final match = RegExp(r'^(#{1,3}) ').firstMatch(line);
  if (match != null) {
    final markerLen = match.group(0)!.length;
    final nextText = text.replaceRange(lineStart, lineStart + markerLen, '');
    final delta = (cursor - lineStart) < markerLen ? -(cursor - lineStart) : -markerLen;
    return TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: cursor + delta),
    );
  }

  const marker = '# ';
  final nextText = text.replaceRange(lineStart, lineStart, marker);
  return TextEditingValue(
    text: nextText,
    selection: TextSelection.collapsed(offset: cursor + marker.length),
  );
}

/// Builds a styled [TextSpan] for editing where `span.toPlainText() == text`.
TextSpan buildMarkdownEditorSpan({
  required String text,
  required TextStyle baseStyle,
  required MarkdownSpanTheme theme,
  TextRange? composingRange,
}) {
  final children = <TextSpan>[];
  _appendParsedDocument(
    text: text,
    baseStyle: baseStyle,
    theme: theme,
    out: children,
    stripMarkers: false,
  );

  if (composingRange != null &&
      composingRange.isValid &&
      !composingRange.isCollapsed &&
      composingRange.end <= text.length) {
    return TextSpan(
      style: baseStyle,
      children: _applyComposingUnderline(children, composingRange),
    );
  }

  return TextSpan(style: baseStyle, children: children);
}

/// Builds a clean read-only [TextSpan] for cards/previews with syntax markers
/// stripped while preserving bold, italic, heading, code, and strikethrough styles.
TextSpan buildMarkdownPreviewSpan({
  required String text,
  required TextStyle baseStyle,
  required MarkdownSpanTheme theme,
}) {
  final children = <TextSpan>[];
  _appendParsedDocument(
    text: text,
    baseStyle: baseStyle,
    theme: theme,
    out: children,
    stripMarkers: true,
  );
  return TextSpan(style: baseStyle, children: children);
}

/// Strips inline and heading Markdown syntax markers from [text], leaving
/// readable plain text consistent with [buildMarkdownPreviewSpan].
String stripMarkdown(String text) {
  if (text.isEmpty) return text;
  const fallbackTheme = MarkdownSpanTheme(
    markerColor: Color(0x00000000),
    codeBackgroundColor: Color(0x00000000),
  );
  return buildMarkdownPreviewSpan(
    text: text,
    baseStyle: const TextStyle(),
    theme: fallbackTheme,
  ).toPlainText();
}

/// Plain heading detector matching `# `, `## `, or `### ` at the start of a line.
final RegExp _headingLinePattern = RegExp(r'^(#{1,3}) (.*)$');

/// Combined inline Markdown matcher.
/// Precedence matters: code > bold+italic > bold > strikethrough > italic > link.
final RegExp _inlinePattern = RegExp(
  r'(`[^`\n]+`)' // 1: inline code
  r'|(\*\*\*(?=\S)(?:.*?\S)\*\*\*)' // 2: bold+italic
  r'|(\*\*(?=\S)(?:.*?\S)\*\*)' // 3: bold **
  r'|((?<![\w])__(?=\S)(?:.*?\S)__(?![\w]))' // 4: bold __
  r'|(~~(?=\S)(?:.*?\S)~~)' // 5: strikethrough
  r'|(\*(?=\S)(?:[^*\n]*?\S|\S)\*)' // 6: italic *
  r'|((?<![\w])_(?=\S)(?:[^_\n]*?\S|\S)_(?![\w]))' // 7: italic _
  r'|(\[\[[^\]]+\]\])', // 8: [[entity link]]
);

void _appendParsedDocument({
  required String text,
  required TextStyle baseStyle,
  required MarkdownSpanTheme theme,
  required List<TextSpan> out,
  required bool stripMarkers,
}) {
  if (text.isEmpty) return;

  final lines = text.split('\n');
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (line.isNotEmpty) {
      final headingMatch = _headingLinePattern.firstMatch(line);
      if (headingMatch != null) {
        final hashes = headingMatch.group(1)!;
        final level = hashes.length;
        final content = headingMatch.group(2)!;
        final baseSize = baseStyle.fontSize ?? 15.0;
        final scale = switch (level) {
          1 => 1.28,
          2 => 1.16,
          _ => 1.07,
        };
        final headingStyle = baseStyle.copyWith(
          fontSize: baseSize * scale,
          fontWeight: level <= 2 ? FontWeight.w700 : FontWeight.w600,
          color: theme.headingColor ?? baseStyle.color,
          letterSpacing: level == 1 ? -0.35 : -0.2,
          height: 1.32,
        );
        if (!stripMarkers) {
          out.add(
            TextSpan(
              text: '$hashes ',
              style: headingStyle.copyWith(
                color: theme.markerColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }
        _appendInlineSpans(
          text: content,
          style: headingStyle,
          theme: theme,
          out: out,
          stripMarkers: stripMarkers,
        );
      } else {
        _appendInlineSpans(
          text: line,
          style: baseStyle,
          theme: theme,
          out: out,
          stripMarkers: stripMarkers,
        );
      }
    }

    if (i < lines.length - 1) {
      out.add(TextSpan(text: '\n', style: baseStyle));
    }
  }
}

void _appendInlineSpans({
  required String text,
  required TextStyle style,
  required MarkdownSpanTheme theme,
  required List<TextSpan> out,
  required bool stripMarkers,
}) {
  if (text.isEmpty) return;

  final markerStyle = style.copyWith(
    color: theme.markerColor,
    fontWeight: FontWeight.w400,
    fontStyle: FontStyle.normal,
    decoration: TextDecoration.none,
  );

  var cursor = 0;
  for (final match in _inlinePattern.allMatches(text)) {
    if (match.start > cursor) {
      out.add(TextSpan(text: text.substring(cursor, match.start), style: style));
    }

    final raw = match.group(0)!;
    if (match.group(1) != null) {
      // Inline code: `code`
      final inner = raw.substring(1, raw.length - 1);
      final baseSize = style.fontSize ?? 15.0;
      final codeStyle = style.copyWith(
        fontFamily: 'monospace',
        fontSize: baseSize * 0.92,
        backgroundColor: theme.codeBackgroundColor,
      );
      if (!stripMarkers) {
        out.add(TextSpan(text: '`', style: markerStyle));
      }
      out.add(TextSpan(text: inner, style: codeStyle));
      if (!stripMarkers) {
        out.add(TextSpan(text: '`', style: markerStyle));
      }
    } else if (match.group(2) != null) {
      // Bold + italic: ***text***
      final inner = raw.substring(3, raw.length - 3);
      final nextStyle = style.copyWith(
        fontWeight: FontWeight.w700,
        fontStyle: FontStyle.italic,
      );
      if (!stripMarkers) {
        out.add(TextSpan(text: '***', style: markerStyle));
      }
      out.add(TextSpan(text: inner, style: nextStyle));
      if (!stripMarkers) {
        out.add(TextSpan(text: '***', style: markerStyle));
      }
    } else if (match.group(3) != null || match.group(4) != null) {
      // Bold: **text** or __text__
      final marker = raw.substring(0, 2);
      final inner = raw.substring(2, raw.length - 2);
      final nextStyle = style.copyWith(fontWeight: FontWeight.w700);
      if (!stripMarkers) {
        out.add(TextSpan(text: marker, style: markerStyle));
      }
      _appendInlineSpans(
        text: inner,
        style: nextStyle,
        theme: theme,
        out: out,
        stripMarkers: stripMarkers,
      );
      if (!stripMarkers) {
        out.add(TextSpan(text: marker, style: markerStyle));
      }
    } else if (match.group(5) != null) {
      // Strikethrough: ~~text~~
      final inner = raw.substring(2, raw.length - 2);
      final nextStyle = style.copyWith(
        decoration: TextDecoration.lineThrough,
        decorationColor: theme.markerColor,
      );
      if (!stripMarkers) {
        out.add(TextSpan(text: '~~', style: markerStyle));
      }
      _appendInlineSpans(
        text: inner,
        style: nextStyle,
        theme: theme,
        out: out,
        stripMarkers: stripMarkers,
      );
      if (!stripMarkers) {
        out.add(TextSpan(text: '~~', style: markerStyle));
      }
    } else if (match.group(6) != null || match.group(7) != null) {
      // Italic: *text* or _text_
      final marker = raw.substring(0, 1);
      final inner = raw.substring(1, raw.length - 1);
      final nextStyle = style.copyWith(fontStyle: FontStyle.italic);
      if (!stripMarkers) {
        out.add(TextSpan(text: marker, style: markerStyle));
      }
      _appendInlineSpans(
        text: inner,
        style: nextStyle,
        theme: theme,
        out: out,
        stripMarkers: stripMarkers,
      );
      if (!stripMarkers) {
        out.add(TextSpan(text: marker, style: markerStyle));
      }
    } else if (match.group(8) != null) {
      // Entity link: [[note:id|Title]] or [[Title]]
      final inner = raw.substring(2, raw.length - 2);
      final pipeIdx = inner.indexOf('|');
      final linkStyle = style.copyWith(
        color: theme.linkColor ?? style.color,
        fontWeight: FontWeight.w500,
      );
      if (stripMarkers) {
        final display = pipeIdx != -1 ? inner.substring(pipeIdx + 1) : inner;
        out.add(TextSpan(text: display, style: linkStyle));
      } else {
        out.add(TextSpan(text: '[[', style: markerStyle));
        out.add(TextSpan(text: inner, style: linkStyle));
        out.add(TextSpan(text: ']]', style: markerStyle));
      }
    }

    cursor = match.end;
  }

  if (cursor < text.length) {
    out.add(TextSpan(text: text.substring(cursor), style: style));
  }
}

/// Applies an underline decoration to the slice covered by [composingRange]
/// while preserving each span's existing Markdown style.
List<TextSpan> _applyComposingUnderline(
  List<TextSpan> spans,
  TextRange composingRange,
) {
  final result = <TextSpan>[];
  var offset = 0;

  for (final span in spans) {
    final text = span.text ?? '';
    if (text.isEmpty) continue;
    final start = offset;
    final end = offset + text.length;
    offset = end;

    if (end <= composingRange.start || start >= composingRange.end) {
      result.add(span);
      continue;
    }

    final localStart = (composingRange.start - start).clamp(0, text.length);
    final localEnd = (composingRange.end - start).clamp(0, text.length);
    final style = span.style ?? const TextStyle();
    final existingDeco = style.decoration;
    final composingDeco = existingDeco == null || existingDeco == TextDecoration.none
        ? TextDecoration.underline
        : TextDecoration.combine([existingDeco, TextDecoration.underline]);

    if (localStart > 0) {
      result.add(TextSpan(text: text.substring(0, localStart), style: style));
    }
    if (localEnd > localStart) {
      result.add(
        TextSpan(
          text: text.substring(localStart, localEnd),
          style: style.copyWith(decoration: composingDeco),
        ),
      );
    }
    if (localEnd < text.length) {
      result.add(TextSpan(text: text.substring(localEnd), style: style));
    }
  }

  return result;
}
