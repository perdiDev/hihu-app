import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/note_model.dart';
import 'google_auth_service.dart';

/// Metadata returned after successfully exporting a note to Google Docs.
@immutable
class GoogleDocsExportResult {
  const GoogleDocsExportResult({
    required this.fileId,
    required this.name,
    this.webViewLink,
  });

  final String fileId;
  final String name;
  final String? webViewLink;
}

/// Exception thrown when exporting a note to Google Docs fails.
class GoogleDocsExportException implements Exception {
  const GoogleDocsExportException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Exports local [NoteModel] instances to native Google Docs using the
/// least-privilege `drive.file` scope and Drive API v3 multipart upload.
///
/// Uploading clean HTML with target mimeType
/// `application/vnd.google-apps.document` converts the note into an editable
/// Google Doc automatically without requiring the Google Docs REST API.
class GoogleDocsExportService {
  GoogleDocsExportService({GoogleAuthService? authService})
      : _authService = authService ?? GoogleAuthService();

  static const String _uploadEndpoint =
      'https://www.googleapis.com/upload/drive/v3/files'
      '?uploadType=multipart&fields=id,name,webViewLink';

  static const String _googleDocMimeType = 'application/vnd.google-apps.document';

  final GoogleAuthService _authService;

  /// Requests `drive.file` access if needed and creates a new Google Doc
  /// containing the formatted contents of [note].
  Future<GoogleDocsExportResult> exportNote(NoteModel note) async {
    if (note.isEmpty) {
      throw const GoogleDocsExportException('Cannot export an empty note.');
    }

    final granted = await _authService.requestDriveFileScope();
    if (!granted) {
      throw const GoogleDocsExportException(
        'Google Drive permission is required to export notes.',
      );
    }

    final title = note.displayTitle;
    final html = buildNoteHtml(note);
    final metadata = jsonEncode({
      'name': title,
      'mimeType': _googleDocMimeType,
    });

    final boundary = 'hihuu_note_${DateTime.now().microsecondsSinceEpoch}';
    final body = '--$boundary\r\n'
        'Content-Type: application/json; charset=UTF-8\r\n\r\n'
        '$metadata\r\n'
        '--$boundary\r\n'
        'Content-Type: text/html; charset=UTF-8\r\n\r\n'
        '$html\r\n'
        '--$boundary--';

    final client = _authService.createAuthClient(
      scopes: const [GoogleAuthService.driveFileScope],
      promptIfNecessary: true,
    );

    try {
      final response = await client.post(
        Uri.parse(_uploadEndpoint),
        headers: {
          'Content-Type': 'multipart/related; boundary=$boundary',
        },
        body: utf8.encode(body),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final detail = _extractApiError(response.body);
        throw GoogleDocsExportException(
          detail ?? 'Export failed (HTTP ${response.statusCode}).',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        throw const GoogleDocsExportException(
          'Google Drive returned an incomplete response.',
        );
      }
      final json = decoded.map((k, v) => MapEntry(k.toString(), v));
      final fileId = json['id'] as String?;
      if (fileId == null || fileId.isEmpty) {
        throw const GoogleDocsExportException(
          'Google Drive returned an incomplete response.',
        );
      }

      return GoogleDocsExportResult(
        fileId: fileId,
        name: (json['name'] as String?) ?? title,
        webViewLink: json['webViewLink'] as String?,
      );
    } on GoogleDocsExportException {
      rethrow;
    } on http.ClientException catch (e) {
      throw GoogleDocsExportException('Network error: ${e.message}');
    } catch (e) {
      throw GoogleDocsExportException('Could not export note: $e');
    } finally {
      client.close();
    }
  }

  /// Builds safe, cleanly formatted HTML suitable for automatic conversion to
  /// a Google Doc.
  static String buildNoteHtml(NoteModel note) {
    final buffer = StringBuffer()
      ..writeln('<!DOCTYPE html>')
      ..writeln('<html><head><meta charset="utf-8"></head>')
      ..writeln(
        '<body style="font-family: Arial, sans-serif; color: #1f1f1f; line-height: 1.55;">',
      );

    buffer.writeln('<h1>${_escapeHtml(note.displayTitle)}</h1>');

    final bodyText = note.content.trim();
    if (bodyText.isNotEmpty) {
      // Avoid duplicating the first line when the note has no explicit title.
      final paragraphs = note.title.trim().isEmpty
          ? bodyText.split('\n').skip(1).toList()
          : bodyText.split('\n');
      for (final line in paragraphs) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) {
          buffer.writeln('<p>&nbsp;</p>');
        } else {
          buffer.writeln('<p>${_escapeHtml(trimmed)}</p>');
        }
      }
    }

    if (note.checklist.isNotEmpty) {
      buffer.writeln('<h2>Checklist</h2>');
      buffer.writeln('<ul style="list-style-type: none; padding-left: 0;">');
      for (final item in note.checklist) {
        final marker = item.isDone ? '&#9745;' : '&#9744;';
        final text = _escapeHtml(item.text.trim().isEmpty ? 'Untitled item' : item.text);
        if (item.isDone) {
          buffer.writeln(
            '<li>$marker <s><span style="color: #6b7280;">$text</span></s></li>',
          );
        } else {
          buffer.writeln('<li>$marker $text</li>');
        }
      }
      buffer.writeln('</ul>');
    }

    if (note.tags.isNotEmpty) {
      final tagsLine = note.tags.map((t) => '#${_escapeHtml(t)}').join('  ');
      buffer.writeln(
        '<p style="color: #5f6368; font-size: 10pt;"><strong>Tags:</strong> $tagsLine</p>',
      );
    }

    buffer
      ..writeln('</body>')
      ..writeln('</html>');

    return buffer.toString();
  }

  static String _escapeHtml(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }

  static String? _extractApiError(String responseBody) {
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is Map<String, Object?>) {
        final error = decoded['error'];
        if (error is Map<String, Object?>) {
          final message = error['message'];
          if (message is String && message.trim().isNotEmpty) {
            return message.trim();
          }
        }
      }
    } catch (_) {}
    return null;
  }
}
