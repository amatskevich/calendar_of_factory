import 'package:calendaroffactory/persistent/custom_shift_data.dart';
import 'package:calendaroffactory/persistent/database_service.dart';
import 'package:calendaroffactory/providers/timetables.dart';

/// Remembers what was saved instead of writing it to SQLite.
class FakeDatabaseService extends DatabaseService {
  final List<Map<String, dynamic>> saved = [];

  FakeDatabaseService() : super.forTests();

  @override
  Future<void> upsertShiftData(CustomShiftData data) async => saved.add(data.toMap());
}

class TimetablesWithFakeDatabase extends Timetables {
  @override
  final FakeDatabaseService databaseService = FakeDatabaseService();

  TimetablesWithFakeDatabase() : super.forTests();
}
