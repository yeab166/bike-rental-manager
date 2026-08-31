/// Represents a persistence-layer exception thrown by the SQLite repository layer.
class DatabaseException implements Exception {
  const DatabaseException({required this.message, this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'DatabaseException(message: $message, cause: $cause)';
}
