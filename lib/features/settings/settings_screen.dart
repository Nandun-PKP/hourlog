import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/date_utils.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/hour_log_repository.dart';
import '../../services/notification_service.dart';
import 'backup_restore_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _reschedule(AppSetting s) async {
    await NotificationService.instance.scheduleAll(
      remindersEnabled: s.remindersEnabled,
      quietStartHour: s.quietStartHour,
      quietEndHour: s.quietEndHour,
      summaryEnabled: s.summaryEnabled,
      summaryHour: s.summaryHour,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(repositoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: StreamBuilder<AppSetting>(
        stream: repo.watchSettings(),
        builder: (context, snapshot) {
          final settings = snapshot.data;
          if (settings == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              SwitchListTile(
                title: const Text('Dark Mode'),
                value: settings.darkMode,
                onChanged: (v) async {
                  await repo.updateSettings(settings.copyWith(darkMode: v));
                },
              ),
              const Divider(),
              SwitchListTile(
                title: const Text('Hourly Reminders'),
                subtitle: const Text('Ask "What did you do?" every hour'),
                value: settings.remindersEnabled,
                onChanged: (v) async {
                  if (v) {
                    await NotificationService.instance.requestPermissions();
                  }
                  final updated = settings.copyWith(remindersEnabled: v);
                  await repo.updateSettings(updated);
                  await _reschedule(updated);
                },
              ),
              ListTile(
                title: const Text('Quiet Hours'),
                subtitle: Text(
                  '${AppDateUtils.formatHour(settings.quietStartHour)} to ${AppDateUtils.formatHour(settings.quietEndHour)} (no reminders)',
                ),
                trailing: const Icon(Icons.bedtime_outlined),
                onTap: () async {
                  final start = await showTimePicker(
                    context: context,
                    initialTime:
                        TimeOfDay(hour: settings.quietStartHour, minute: 0),
                    helpText: 'Quiet Hours Start',
                  );
                  if (start == null || !context.mounted) return;
                  final end = await showTimePicker(
                    context: context,
                    initialTime:
                        TimeOfDay(hour: settings.quietEndHour, minute: 0),
                    helpText: 'Quiet Hours End',
                  );
                  if (end == null) return;
                  final updated = settings.copyWith(
                    quietStartHour: start.hour,
                    quietEndHour: end.hour,
                  );
                  await repo.updateSettings(updated);
                  await _reschedule(updated);
                },
              ),
              SwitchListTile(
                title: const Text('End-of-Day Summary'),
                subtitle: Text(
                    'Daily at ${AppDateUtils.formatHour(settings.summaryHour)}'),
                value: settings.summaryEnabled,
                onChanged: (v) async {
                  final updated = settings.copyWith(summaryEnabled: v);
                  await repo.updateSettings(updated);
                  await _reschedule(updated);
                },
              ),
              ListTile(
                title: const Text('Test Notification'),
                subtitle: const Text('Send a sample reminder right now'),
                leading: const Icon(Icons.notifications_active_outlined),
                onTap: () => NotificationService.instance.showTestNotification(),
              ),
              ListTile(
                title: const Text('Battery Optimization'),
                subtitle: const Text(
                    'Allow HourLog to run in background for reliable reminders'),
                leading: const Icon(Icons.battery_saver),
                onTap: () async {
                  await NotificationService.instance
                      .requestDisableBatteryOptimization();
                },
              ),
              const Divider(),
              ListTile(
                title: const Text('Export to CSV'),
                leading: const Icon(Icons.table_view),
                onTap: () => BackupRestoreService.exportToCsv(repo),
              ),
              ListTile(
                title: const Text('Backup Database'),
                leading: const Icon(Icons.backup_outlined),
                onTap: () => BackupRestoreService.backupDatabase(),
              ),
              ListTile(
                title: const Text('Restore Database'),
                subtitle: const Text('Restart app after restoring'),
                leading: const Icon(Icons.restore),
                onTap: () async {
                  final ok = await BackupRestoreService.restoreDatabase();
                  if (context.mounted && ok) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text(
                              'Database restored. Please restart HourLog.')),
                    );
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
