import 'package:drift/drift.dart';

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 40)();
  IntColumn get colorValue => integer()();
  IntColumn get iconCodePoint => integer()();
  IntColumn get type => integer()(); // 0=productive, 1=neutral, 2=wasted
  IntColumn get dailyGoalHours => integer().withDefault(const Constant(0))();
}
