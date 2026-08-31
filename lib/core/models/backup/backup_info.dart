import 'dart:io';

/// Immutable metadata describing a single available local backup.
class BackupInfo {
  const BackupInfo({
    required this.filePath,
    required this.fileName,
    required this.backupDate,
    required this.fileSizeBytes,
  });

  final String filePath;
  final String fileName;
  final DateTime backupDate;
  final int fileSizeBytes;

  static Future<BackupInfo?> fromFile(File file) async {
    if (!await file.exists()) {
      return null;
    }

    final fileName = file.uri.pathSegments.last;
    final timestampMatch = RegExp(
      r'^bike_rental_backup_(\d{4})-(\d{2})-(\d{2})-(\d{6})\.db$',
    ).firstMatch(fileName);

    if (timestampMatch != null) {
      try {
        final timePart = timestampMatch.group(4)!;
        final backupDate = DateTime(
          int.parse(timestampMatch.group(1)!),
          int.parse(timestampMatch.group(2)!),
          int.parse(timestampMatch.group(3)!),
          int.parse(timePart.substring(0, 2)),
          int.parse(timePart.substring(2, 4)),
          int.parse(timePart.substring(4, 6)),
        );

        return BackupInfo(
          filePath: file.path,
          fileName: fileName,
          backupDate: backupDate,
          fileSizeBytes: await file.length(),
        );
      } on FormatException {
        // Fall through to lastModified fallback below.
      }
    }

    return BackupInfo(
      filePath: file.path,
      fileName: fileName,
      backupDate: await file.lastModified(),
      fileSizeBytes: await file.length(),
    );
  }
}
