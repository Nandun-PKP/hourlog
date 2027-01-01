import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/date_utils.dart';
import '../../data/repositories/hour_log_repository.dart';
import 'multi_hour_sheet.dart';
import 'quick_add_sheet.dart';

class TimelineScreen extends ConsumerStatefulWidget {
  final int? initialHourToOpen;

  const TimelineScreen({super.key, this.initialHourToOpen});

  @override
  ConsumerState<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends ConsumerState<TimelineScreen> {
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    if (widget.initialHourToOpen != null && widget.initialHourToOpen! >= 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openQuickAdd(widget.initialHourToOpen!, null);
      });
    }
  }

  void _openQuickAdd(int hour, HourLogWithCategory? existing) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => QuickAddSheet(
        dateKey: AppDateUtils.toDateKey(_selectedDate),
        hour: hour,
        existing: existing,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(repositoryProvider);
    final dateKey = AppDateUtils.toDateKey(_selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: const Text('HourLog'),
        actions: [
          FutureBuilder<int>(
            future: repo.calculateStreak(),
            builder: (context, snap) {
              final streak = snap.data ?? 0;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Chip(
                  avatar: const Icon(Icons.local_fire_department,
                      color: Colors.orange, size: 18),
                  label: Text('$streak d'),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Fill multiple hours',
            icon: const Icon(Icons.playlist_add),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (_) => MultiHourSheet(dateKey: dateKey),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => setState(() {
                    _selectedDate =
                        _selectedDate.subtract(const Duration(days: 1));
                  }),
                ),
                TextButton(
                  onPressed: () => setState(() => _selectedDate = DateTime.now()),
                  child: Text(
                    AppDateUtils.formatDisplayDate(_selectedDate),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => setState(() {
                    _selectedDate = _selectedDate.add(const Duration(days: 1));
                  }),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<HourLogWithCategory>>(
              stream: repo.watchLogsForDate(dateKey),
              builder: (context, snapshot) {
                final logs = snapshot.data ?? [];
                final byHour = {for (final item in logs) item.log.hour: item};

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  itemCount: 24,
                  itemBuilder: (context, hour) {
                    final item = byHour[hour];
                    final isEmpty = item == null;
                    final color = isEmpty
                        ? Theme.of(context).colorScheme.surfaceContainerHighest
                        : Color(item.category.colorValue);

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: isEmpty
                          ? Theme.of(context)
                              .colorScheme
                              .primaryContainer
                              .withOpacity(0.25)
                          : null,
                      child: ListTile(
                        onTap: () => _openQuickAdd(hour, item),
                        leading: CircleAvatar(
                          backgroundColor: isEmpty ? Colors.transparent : color,
                          child: isEmpty
                              ? const Icon(Icons.add, size: 20)
                              : Icon(
                                  IconData(item.category.iconCodePoint,
                                      fontFamily: 'MaterialIcons'),
                                  color: Colors.white,
                                  size: 20,
                                ),
                        ),
                        title: Text(
                          isEmpty ? 'Tap to log...' : item.log.activity,
                          style: TextStyle(
                            fontWeight:
                                isEmpty ? FontWeight.normal : FontWeight.w600,
                            fontStyle:
                                isEmpty ? FontStyle.italic : FontStyle.normal,
                          ),
                        ),
                        subtitle: Text(
                          isEmpty
                              ? AppDateUtils.formatHourRange(hour)
                              : '${AppDateUtils.formatHourRange(hour)} • ${item.category.name}${item.log.note.isNotEmpty ? ' • ${item.log.note}' : ''}',
                        ),
                        trailing: isEmpty
                            ? const Icon(Icons.chevron_right)
                            : null,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
