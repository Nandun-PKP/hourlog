import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/constants/default_categories.dart';
import 'tables/categories_table.dart';
import 'tables/hour_logs_table.dart';
import 'tables/settings_table.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Categories, HourLogs, AppSettings])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _seedDefaults();
        },
      );

  Future<void> _seedDefaults() async {
    for (final cat in defaultCategories) {
      await into(categories).insert(
        CategoriesCompanion.insert(
          name: cat.name,
          colorValue: cat.colorValue,
          iconCodePoint: cat.iconCodePoint,
          type: cat.type.index,
          dailyGoalHours: Value(cat.dailyGoalHours),
        ),
      );
    }
    await into(appSettings).insert(const AppSettingsCompanion());
  }

  static Future<File> getDatabaseFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, 'hourlog.sqlite'));
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final file = await AppDatabase.getDatabaseFile();
    return NativeDatabase.createInBackground(file);
  });
}
