import 'package:drift/drift.dart';

@DataClassName('AppSetting')
class AppSettings extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get quietStartHour => integer().withDefault(const Constant(23))();
  IntColumn get quietEndHour => integer().withDefault(const Constant(6))();
  BoolColumn get remindersEnabled => boolean().withDefault(const Constant(true))();
  BoolColumn get summaryEnabled => boolean().withDefault(const Constant(true))();
  IntColumn get summaryHour => integer().withDefault(const Constant(21))();
  BoolColumn get darkMode => boolean().withDefault(const Constant(false))();
}
