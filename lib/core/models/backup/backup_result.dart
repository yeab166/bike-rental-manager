/// Result return type for backup/restore operations.
class BackupResult {
  const BackupResult({
    required this.success,
    required this.message,
    this.filePath,
  });

  final bool success;
  final String message;
  final String? filePath;

  factory BackupResult.success({required String message, String? filePath}) {
    return BackupResult(success: true, message: message, filePath: filePath);
  }

  factory BackupResult.failure({required String message}) {
    return BackupResult(success: false, message: message);
  }
}
