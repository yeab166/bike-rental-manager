import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sqflite;

import '../database/database_constants.dart';

/// Service that knows how to locate and read the local SQLite database file.
class DatabaseFileService {
  DatabaseFileService._();

  static final DatabaseFileService instance = DatabaseFileService._();

  Future<String> get databasePath async {
    final databasesPath = await sqflite.getDatabasesPath();
    return p.join(databasesPath, DatabaseConstants.databaseName);
  }

  Future<File> get databaseFile async {
    final path = await databasePath;
    return File(path);
  }

  Future<bool> databaseExists() async {
    final file = await databaseFile;
    return file.exists();
  }
}
