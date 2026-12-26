import 'package:flutter/services.dart';

/// Saves JSON or CSV backups directly via Android's native file picker
/// (`ACTION_CREATE_DOCUMENT`), implemented in `MainActivity.kt`.
class VaultFiles {
  static const MethodChannel _channel = MethodChannel('ledgr/files');

  /// Returns `true` if saved, `false` if the user cancelled the picker.
  /// Throws [PlatformException] if the picker/write fails.
  static Future<bool> saveBackup({
    required String text,
    required bool csv,
  }) async {
    final now = DateTime.now();
    final date =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final saved = await _channel.invokeMethod<bool>('save', {
      'text': text,
      'csv': csv,
      'date': date,
    });
    return saved == true;
  }
}
