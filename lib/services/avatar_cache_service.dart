import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' show getDatabasesPath;

/// Caches user account avatar images on disk so they remain available offline.
class AvatarCacheService {
  AvatarCacheService({
    http.Client? client,
    Future<Directory> Function()? cacheDirectoryProvider,
  })  : _client = client ?? http.Client(),
        _cacheDirectoryProvider =
            cacheDirectoryProvider ?? _defaultCacheDirectory;

  static final AvatarCacheService instance = AvatarCacheService();

  static const String _cacheFolderName = 'avatar_cache';
  static const Duration _requestTimeout = Duration(seconds: 10);

  final http.Client _client;
  final Future<Directory> Function() _cacheDirectoryProvider;
  final Map<String, Future<File?>> _inFlight = {};

  static Future<Directory> _defaultCacheDirectory() async {
    final dbDir = await getDatabasesPath();
    final dir = Directory(p.join(p.dirname(dbDir), _cacheFolderName));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  String _fileNameForUrl(String url) {
    final hash = sha256.convert(utf8.encode(url)).toString();
    return '$hash.img';
  }

  Future<File> _fileForUrl(String url) async {
    final dir = await _cacheDirectoryProvider();
    return File(p.join(dir.path, _fileNameForUrl(url)));
  }

  /// Returns the cached local file for [url] if it exists and is non-empty.
  Future<File?> getCachedFile(String url) async {
    if (url.isEmpty) return null;
    try {
      final file = await _fileForUrl(url);
      if (await file.exists() && await file.length() > 0) {
        return file;
      }
    } catch (_) {
      // Ignore filesystem errors and fall back to network/initial.
    }
    return null;
  }

  /// Downloads [url] and stores it locally. Returns `null` on failure.
  Future<File?> downloadAndCache(String url) async {
    if (url.isEmpty) return null;

    final existing = _inFlight[url];
    if (existing != null) return existing;

    final future = _performDownload(url);
    _inFlight[url] = future;
    try {
      return await future;
    } finally {
      _inFlight.remove(url);
    }
  }

  Future<File?> _performDownload(String url) async {
    try {
      final uri = Uri.tryParse(url);
      if (uri == null || !uri.hasScheme || !uri.hasAuthority) return null;

      final response = await _client.get(uri).timeout(_requestTimeout);
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
        return null;
      }

      final target = await _fileForUrl(url);
      await target.parent.create(recursive: true);

      final tmpFile = File('${target.path}.tmp');
      await tmpFile.writeAsBytes(response.bodyBytes, flush: true);
      if (await target.exists()) {
        await target.delete();
      }
      return await tmpFile.rename(target.path);
    } catch (_) {
      return null;
    }
  }

  /// Returns the cached file if available; otherwise downloads and caches it.
  Future<File?> getOrFetch(String url) async {
    final cached = await getCachedFile(url);
    if (cached != null) return cached;
    return downloadAndCache(url);
  }
}
