import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';

class BackupService {
  const BackupService._();

  /// Opens the system share sheet so the user can save the backup to Drive,
  /// Files, WhatsApp, e-mail, etc.
  static Future<void> shareJson(String json, String fileName) async {
    final bytes = Uint8List.fromList(utf8.encode(json));
    await Share.shareXFiles(
      [XFile.fromData(bytes, mimeType: 'application/json', name: fileName)],
      fileNameOverrides: [fileName],
      subject: 'Spendly backup',
    );
  }

  /// Lets the user pick a backup file and returns its text, or null if cancelled.
  static Future<String?> pickJson() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final bytes = result.files.single.bytes;
    if (bytes == null) return null;
    return utf8.decode(bytes);
  }
}
