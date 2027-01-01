import 'package:drift/drift.dart';
import 'categories_table.dart';

@DataClassName('HourLogEntry')
class HourLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get dateKey => text().withLength(min: 10, max: 10)();
  IntColumn get hour => integer()(); // 0..23
  TextColumn get activity => text().withLength(min: 1, max: 120)();
  IntColumn get categoryId => integer().references(Categories, #id)();
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
        {dateKey, hour},
      ];
}
