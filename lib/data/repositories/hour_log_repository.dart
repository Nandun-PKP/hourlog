import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/app_database.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final repositoryProvider = Provider<HourLogRepository>((ref) {
  return HourLogRepository(ref.watch(databaseProvider));
});

class HourLogWithCategory {
  final HourLogEntry log;
  final Category category;

  HourLogWithCategory({required this.log, required this.category});
}

class HourLogRepository {
  final AppDatabase db;

  HourLogRepository(this.db);

  // Categories
  Stream<List<Category>> watchCategories() {
    return (db.select(db.categories)..orderBy([(t) => OrderingTerm.asc(t.id)])).watch();
  }

  Future<List<Category>> getCategories() {
    return (db.select(db.categories)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
  }

  Future<int> addCategory({
    required String name,
    required int colorValue,
    required int iconCodePoint,
    required int type,
    int dailyGoalHours = 0,
  }) {
    return db.into(db.categories).insert(
          CategoriesCompanion.insert(
            name: name,
            colorValue: colorValue,
            iconCodePoint: iconCodePoint,
            type: type,
            dailyGoalHours: Value(dailyGoalHours),
          ),
        );
  }

  Future<void> updateCategory(Category category) {
    return db.update(db.categories).replace(category);
  }

  Future<void> deleteCategory(int id) async {
    await (db.delete(db.hourLogs)..where((t) => t.categoryId.equals(id))).go();
    await (db.delete(db.categories)..where((t) => t.id.equals(id))).go();
  }

  // Hour Logs
  Stream<List<HourLogWithCategory>> watchLogsForDate(String dateKey) {
    final query = db.select(db.hourLogs).join([
      innerJoin(db.categories, db.categories.id.equalsExp(db.hourLogs.categoryId)),
    ])
      ..where(db.hourLogs.dateKey.equals(dateKey))
      ..orderBy([OrderingTerm.asc(db.hourLogs.hour)]);

    return query.watch().map((rows) {
      return rows
          .map((r) => HourLogWithCategory(
                log: r.readTable(db.hourLogs),
                category: r.readTable(db.categories),
              ))
          .toList();
    });
  }

  Future<List<HourLogWithCategory>> getLogsForMonth(String monthKey) async {
    final query = db.select(db.hourLogs).join([
      innerJoin(db.categories, db.categories.id.equalsExp(db.hourLogs.categoryId)),
    ])
      ..where(db.hourLogs.dateKey.like('$monthKey%'))
      ..orderBy([
        OrderingTerm.asc(db.hourLogs.dateKey),
        OrderingTerm.asc(db.hourLogs.hour),
      ]);

    final rows = await query.get();
    return rows
        .map((r) => HourLogWithCategory(
              log: r.readTable(db.hourLogs),
              category: r.readTable(db.categories),
            ))
        .toList();
  }

  Future<List<HourLogWithCategory>> getAllLogs() async {
    final query = db.select(db.hourLogs).join([
      innerJoin(db.categories, db.categories.id.equalsExp(db.hourLogs.categoryId)),
    ])
      ..orderBy([
        OrderingTerm.desc(db.hourLogs.dateKey),
        OrderingTerm.desc(db.hourLogs.hour),
      ]);

    final rows = await query.get();
    return rows
        .map((r) => HourLogWithCategory(
              log: r.readTable(db.hourLogs),
              category: r.readTable(db.categories),
            ))
        .toList();
  }

  Future<void> upsertHourLog({
    required String dateKey,
    required int hour,
    required String activity,
    required int categoryId,
    String note = '',
  }) async {
    await db.into(db.hourLogs).insertOnConflictUpdate(
          HourLogsCompanion.insert(
            dateKey: dateKey,
            hour: hour,
            activity: activity,
            categoryId: categoryId,
            note: Value(note),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  Future<void> upsertMultipleHours({
    required String dateKey,
    required List<int> hours,
    required String activity,
    required int categoryId,
    String note = '',
  }) async {
    await db.batch((batch) {
      for (final h in hours) {
        batch.insert(
          db.hourLogs,
          HourLogsCompanion.insert(
            dateKey: dateKey,
            hour: h,
            activity: activity,
            categoryId: categoryId,
            note: Value(note),
            updatedAt: Value(DateTime.now()),
          ),
          onConflict: DoUpdate((old) => HourLogsCompanion(
                activity: Value(activity),
                categoryId: Value(categoryId),
                note: Value(note),
                updatedAt: Value(DateTime.now()),
              )),
        );
      }
    });
  }

  Future<void> deleteHourLog(String dateKey, int hour) {
    return (db.delete(db.hourLogs)
          ..where((t) => t.dateKey.equals(dateKey) & t.hour.equals(hour)))
        .go();
  }

  Future<List<String>> getRecentActivities({int limit = 8}) async {
    final rows = await (db.select(db.hourLogs)
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])
          ..limit(30))
        .get();
    final seen = <String>{};
    final result = <String>[];
    for (final r in rows) {
      if (seen.add(r.activity)) {
        result.add(r.activity);
        if (result.length >= limit) break;
      }
    }
    return result;
  }

  Future<HourLogEntry?> getLastLoggedHourBefore(String dateKey, int hour) async {
    final rows = await (db.select(db.hourLogs)
          ..where((t) =>
              t.dateKey.equals(dateKey) & t.hour.isSmallerThanValue(hour))
          ..orderBy([(t) => OrderingTerm.desc(t.hour)])
          ..limit(1))
        .get();
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> calculateStreak() async {
    final rows = await db.customSelect(
      'SELECT date_key, COUNT(*) as cnt FROM hour_logs GROUP BY date_key ORDER BY date_key DESC',
    ).get();

    final fullDays = <String>{};
    for (final r in rows) {
      if (r.read<int>('cnt') >= 24) {
        fullDays.add(r.read<String>('date_key'));
      }
    }

    int streak = 0;
    var checkDate = DateTime.now();
    // If today is not yet 24h, start checking from yesterday
    final todayKey =
        '${checkDate.year.toString().padLeft(4, '0')}-${checkDate.month.toString().padLeft(2, '0')}-${checkDate.day.toString().padLeft(2, '0')}';
    if (!fullDays.contains(todayKey)) {
      checkDate = checkDate.subtract(const Duration(days: 1));
    }

    while (true) {
      final key =
          '${checkDate.year.toString().padLeft(4, '0')}-${checkDate.month.toString().padLeft(2, '0')}-${checkDate.day.toString().padLeft(2, '0')}';
      if (fullDays.contains(key)) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  // Settings
  Stream<AppSetting> watchSettings() {
    return (db.select(db.appSettings)..limit(1)).watchSingle();
  }

  Future<AppSetting> getSettings() {
    return (db.select(db.appSettings)..limit(1)).getSingle();
  }

  Future<void> updateSettings(AppSetting setting) {
    return db.update(db.appSettings).replace(setting);
  }
}
