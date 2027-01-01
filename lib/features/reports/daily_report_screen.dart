import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/default_categories.dart';
import '../../core/utils/date_utils.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/hour_log_repository.dart';

class DailyReportScreen extends ConsumerStatefulWidget {
  const DailyReportScreen({super.key});

  @override
  ConsumerState<DailyReportScreen> createState() => _DailyReportScreenState();
}

class _DailyReportScreenState extends ConsumerState<DailyReportScreen> {
  DateTime _selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(repositoryProvider);
    final dateKey = AppDateUtils.toDateKey(_selectedDate);

    return Scaffold(
      appBar: AppBar(title: const Text('Daily Report')),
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
                Text(
                  AppDateUtils.formatDisplayDate(_selectedDate),
                  style: Theme.of(context).textTheme.titleMedium,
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
                if (logs.isEmpty) {
                  return const Center(
                    child: Text('No hours logged for this day yet.'),
                  );
                }

                final totalHours = logs.length;
                final productiveHours = logs
                    .where((e) =>
                        e.category.type == CategoryType.productive.index)
                    .length;
                final productivePct =
                    ((productiveHours / totalHours) * 100).round();

                final Map<int, int> countsByCatId = {};
                final Map<int, Category> catById = {};
                for (final item in logs) {
                  countsByCatId[item.category.id] =
                      (countsByCatId[item.category.id] ?? 0) + 1;
                  catById[item.category.id] = item.category;
                }

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            title: 'Total Logged',
                            value: '$totalHours / 24 h',
                            icon: Icons.access_time,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatCard(
                            title: 'Productive',
                            value: '$productivePct%',
                            icon: Icons.trending_up,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 220,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 42,
                          sections: countsByCatId.entries.map((entry) {
                            final cat = catById[entry.key]!;
                            return PieChartSectionData(
                              color: Color(cat.colorValue),
                              value: entry.value.toDouble(),
                              title: '${entry.value}h',
                              radius: 64,
                              titleStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Category Breakdown & Daily Goals',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    StreamBuilder<List<Category>>(
                      stream: repo.watchCategories(),
                      builder: (context, catSnap) {
                        final allCats = catSnap.data ?? [];
                        return Column(
                          children: allCats.map((cat) {
                            final hours = countsByCatId[cat.id] ?? 0;
                            if (hours == 0 && cat.dailyGoalHours == 0) {
                              return const SizedBox.shrink();
                            }
                            final goal = cat.dailyGoalHours;
                            final progress = goal > 0
                                ? (hours / goal).clamp(0.0, 1.0)
                                : 0.0;
                            return Card(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            CircleAvatar(
                                              radius: 12,
                                              backgroundColor:
                                                  Color(cat.colorValue),
                                              child: Icon(
                                                IconData(cat.iconCodePoint,
                                                    fontFamily:
                                                        'MaterialIcons'),
                                                size: 14,
                                                color: Colors.white,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(cat.name,
                                                style: const TextStyle(
                                                    fontWeight:
                                                        FontWeight.w600)),
                                          ],
                                        ),
                                        Text(
                                          goal > 0
                                              ? '$hours / $goal h'
                                              : '$hours h',
                                        ),
                                      ],
                                    ),
                                    if (goal > 0) ...[
                                      const SizedBox(height: 8),
                                      LinearProgressIndicator(
                                        value: progress,
                                        color: Color(cat.colorValue),
                                        minHeight: 6,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 8),
            Text(title, style: Theme.of(context).textTheme.bodySmall),
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
          ],
        ),
      ),
    );
  }
}
