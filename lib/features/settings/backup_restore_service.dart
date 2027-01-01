import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/hour_log_repository.dart';

class BackupRestoreService {
  static Future<void> exportToCsv(HourLogRepository repo) async {
    final logs = await repo.getAllLogs();
    final buffer = StringBuffer();
    buffer.writeln('date,hour,activity,category,note');
    for (final item in logs) {
      final act = item.log.activity.replaceAll('"', '""');
      final cat = item.category.name.replaceAll('"', '""');
      final note = item.log.note.replaceAll('"', '""');
      buffer.writeln(
          '${item.log.dateKey},${item.log.hour},"$act","$cat","$note"');
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/hourlog_export.csv');
    await file.writeAsString(buffer.toString());
    await Share.shareXFiles([XFile(file.path)], text: 'HourLog CSV Export');
  }

  static Future<void> backupDatabase() async {
    final dbFile = await AppDatabase.getDatabaseFile();
    if (!await dbFile.exists()) return;
    await Share.shareXFiles([XFile(dbFile.path)], text: 'HourLog Database Backup');
  }

  static Future<bool> restoreDatabase() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    if (result == null || result.files.single.path == null) return false;
    final source = File(result.files.single.path!);
    final target = await AppDatabase.getDatabaseFile();
    await source.copy(target.path);
    return true;
  }
}
