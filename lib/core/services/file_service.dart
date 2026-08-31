import 'dart:io';
import 'package:path_provider/path_provider.dart' as path_provider;

import '../models/export/export_data.dart';

/// Service for file operations and permission handling.
class FileService {
  FileService._();

  static final FileService instance = FileService._();

  /// Requests storage permission for writing files.
  ///
  /// Exports are saved to the app-private documents directory, which does not
  /// require legacy external storage permission on modern Android versions.
  Future<bool> requestStoragePermission() async {
    return true;
  }

  /// Gets the application documents directory for saving files.
  Future<Directory> getApplicationDocumentsDirectory() async {
    return await path_provider.getApplicationDocumentsDirectory();
  }

  /// Gets the external storage directory for saving files (Android).
  Future<Directory?> getExternalStorageDirectory() async {
    if (Platform.isAndroid) {
      return await path_provider.getExternalStorageDirectory();
    }
    return null;
  }

  /// Gets the downloads directory for saving files.
  Future<Directory?> getDownloadsDirectory() async {
    if (Platform.isAndroid) {
      return await path_provider.getDownloadsDirectory();
    }
    return null;
  }

  /// Generates a filename based on report type and date.
  String generateFilename(
    ReportType reportType,
    DateTime date, {
    String format = 'pdf',
  }) {
    final dateStr = _formatDate(date);

    switch (reportType) {
      case ReportType.daily:
        return 'daily_report_$dateStr.$format';
      case ReportType.weekly:
        final weekNumber = _getWeekNumber(date);
        return 'weekly_report_${date.year}_week_$weekNumber.$format';
      case ReportType.monthly:
        return 'monthly_report_${date.year}_${date.month.toString().padLeft(2, '0')}.$format';
      case ReportType.bikeStatistics:
        return 'bike_statistics_$dateStr.$format';
      case ReportType.rentalHistory:
        return 'rental_history_$dateStr.$format';
    }
  }

  /// Saves bytes to a file in the specified directory.
  Future<File> saveFile({
    required Directory directory,
    required String filename,
    required List<int> bytes,
  }) async {
    final file = File('${directory.path}/$filename');
    return await file.writeAsBytes(bytes);
  }

  /// Checks if a file exists at the given path.
  bool fileExists(String path) {
    return File(path).existsSync();
  }

  /// Deletes a file at the given path.
  Future<void> deleteFile(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Gets the file size in bytes.
  Future<int> getFileSize(String path) async {
    final file = File(path);
    if (await file.exists()) {
      return await file.length();
    }
    return 0;
  }

  String _formatDate(DateTime date) {
    return '${date.year}_${date.month.toString().padLeft(2, '0')}_${date.day.toString().padLeft(2, '0')}';
  }

  int _getWeekNumber(DateTime date) {
    final firstDayOfYear = DateTime(date.year, 1, 1);
    final dayOfYear = date.difference(firstDayOfYear).inDays + 1;
    return ((dayOfYear - 1) / 7).floor() + 1;
  }
}
