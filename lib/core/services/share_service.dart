import 'dart:io';
import 'package:share_plus/share_plus.dart';

/// Service for sharing files through the platform share sheet.
class ShareService {
  ShareService._();

  static final ShareService instance = ShareService._();

  /// Shares a file through the platform share sheet.
  Future<void> shareFile({
    required String filePath,
    String? subject,
    String? text,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('File does not exist: $filePath');
    }

    await Share.shareXFiles([XFile(filePath)], subject: subject, text: text);
  }

  /// Shares multiple files through the platform share sheet.
  Future<void> shareFiles({
    required List<String> filePaths,
    String? subject,
    String? text,
  }) async {
    final xFiles = <XFile>[];
    for (final path in filePaths) {
      final file = File(path);
      if (await file.exists()) {
        xFiles.add(XFile(path));
      }
    }

    if (xFiles.isEmpty) {
      throw Exception('No valid files to share');
    }

    await Share.shareXFiles(xFiles, subject: subject, text: text);
  }

  /// Shares text content through the platform share sheet.
  Future<void> shareText({required String text, String? subject}) async {
    await Share.share(text, subject: subject);
  }
}
