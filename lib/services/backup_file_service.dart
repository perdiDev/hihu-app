import 'package:flutter/services.dart';

/// Handles exporting and importing backup `.json` files via Android's Storage
/// Access Framework (`ACTION_CREATE_DOCUMENT` / `ACTION_OPEN_DOCUMENT`) without
/// requiring broad storage permissions or extra plugins.
class BackupFileService {
  const BackupFileService._();

  static const MethodChannel _channel =
      MethodChannel('com.perdidev.hihuu/backup_file');

  /// Opens the system Save dialog to write [content] into a `.json` file.
  /// Returns `true` when saved, or `false` if the user canceled.
  static Future<bool> saveBackupFile({
    required String fileName,
    required String content,
  }) async {
    final saved = await _channel.invokeMethod<bool>(
      'saveBackupFile',
      <String, Object?>{
        'fileName': fileName,
        'content': content,
      },
    );
    return saved == true;
  }

  /// Opens the system Open dialog to pick a backup `.json` file.
  /// Returns the UTF-8 file content, or `null` if the user canceled.
  static Future<String?> pickBackupFile() {
    return _channel.invokeMethod<String>('pickBackupFile');
  }
}
