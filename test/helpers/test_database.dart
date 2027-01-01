import 'dart:ffi';
import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqlite3/open.dart';

/// Makes sqflite use a real SQLite database in a new temporary directory.
/// Returns the directory, which the caller should delete.
Future<Directory> useTemporaryDatabase() async {
  final directory = await Directory.systemTemp.createTemp('calendar_of_factory_test');
  databaseFactory = createDatabaseFactoryFfi(ffiInit: _initSqlite);
  await databaseFactory.setDatabasesPath(directory.path);
  return directory;
}

void _initSqlite() {
  // Without the SQLite development package only the versioned library exists.
  open.overrideFor(OperatingSystem.linux, () {
    try {
      return DynamicLibrary.open('libsqlite3.so');
    } on ArgumentError {
      return DynamicLibrary.open('libsqlite3.so.0');
    }
  });
}
