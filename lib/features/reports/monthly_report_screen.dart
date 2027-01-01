import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/default_categories.dart';
import '../../core/utils/date_utils.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/hour_log_repository.dart';

class MonthlyReportScreen extends ConsumerStatefulWidget {
  const MonthlyReportScreen({super.key});

  @override
  ConsumerState<MonthlyReportScreen> createState() =>
      _MonthlyReportScreenState();
}

class _MonthlyReportScreenState extends ConsumerState<MonthlyReportScreen> {
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(repositoryProvider);
    final monthKey = AppDateUtils.toMonthKey(_selectedMonth);
    final prevMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    final prevMonthKey = AppDateUtils.toMonthKey(prevMonth);

    return Scaffold(
      appBar: AppBar(title: const Text('Monthly Report')),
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
                    _selectedMonth = DateTime(
                        _selectedMonth.year, _selectedMonth.month - 1);
                  }),
                ),
                Text(
                  DateFormat('MMMM yyyy').format(_selectedMonth),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => setState(() {
                    _selectedMonth = DateTime(
                        _selectedMonth.year, _selectedMonth.month + 1);
                  }),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<List<HourLogWithCategory>>>(
              future: Future.wait([
                repo.getLogsForMonth(monthKey),
                repo.getLogsForMonth(prevMonthKey),
              ]),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final logs = snapshot.data![0];
                final prevLogs = snapshot.data![1];

                if (logs.isEmpty) {
                  return const Center(
                    child: Text('No hours logged for this month yet.'),
                  );
                }

                // Group by day
                final Map<int, int> hoursPerDay = {};
                final Map<String, int> productivePerDay = {};
                final Map<int, int> catTotals = {};
                final Map<int, Category> catMap = {};

                for (final item in logs) {
                  final day = int.parse(item.log.dateKey.substring(8, 10));
                  hoursPerDay[day] = (hoursPerDay[day] ?? 0) + 1;
                  if (item.category.type == CategoryType.productive.index) {
                    productivePerDay[item.log.dateKey] =
                        (productivePerDay[item.log.dateKey] ?? 0) + 1;
                  } else {
                    productivePerDay.putIfAbsent(item.log.dateKey, () => 0);
                  }
                  catTotals[item.category.id] =
                      (catTotals[item.category.id] ?? 0) + 1;
                  catMap[item.category.id] = item.category;
                }

                String? bestDay;
                int bestProd = -1;
                String? worstDay;
                int worstProd = 999;
                productivePerDay.forEach((day, prod) {
                  if (prod > bestProd) {
                    bestProd = prod;
                    bestDay = day;
                  }
                  if (prod < worstProd) {
                    worstProd = prod;
                    worstDay = day;
                  }
                });

                final currentProdTotal = logs
                    .where((e) =>
                        e.category.type == CategoryType.productive.index)
                    .length;
                final prevProdTotal = prevLogs
                    .where((e) =>
                        e.category.type == CategoryType.productive.index)
                    .length;
                final diffProd = currentProdTotal - prevProdTotal;

                final daysInMonth = DateUtils.getDaysInMonth(
                    _selectedMonth.year, _selectedMonth.month);

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      'Hours Logged Per Day',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 200,
                      child: BarChart(
                        BarChartData(
                          maxY: 24,
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                interval: 5,
                                getTitlesWidget: (val, _) => Text(
                                  val.toInt().toString(),
                                  style: const TextStyle(fontSize: 10),
                                ),
                              ),
                            ),
                          ),
                          barGroups: List.generate(daysInMonth, (i) {
                            final day = i + 1;
                            final count = (hoursPerDay[day] ?? 0).toDouble();
                            return BarChartGroupData(
                              x: day,
                              barRods: [
                                BarChartRodData(
                                  toY: count,
                                  width: 6,
                                  color: Theme.of(context).colorScheme.primary,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ],
                            );
                          }),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Month Comparison',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Total logged: ${logs.length}h (last month: ${prevLogs.length}h)',
                            ),
                            Text(
                              'Productive hours: $currentProdTotal h (${diffProd >= 0 ? '+$diffProd' : '$diffProd'}h vs last month)',
                            ),
                            if (bestDay != null)
                              Text('Best day: $bestDay ($bestProd h productive)'),
                            if (worstDay != null)
                              Text(
                                  'Worst day: $worstDay ($worstProd h productive)'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Category Totals',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    ...catTotals.entries.map((entry) {
                      final cat = catMap[entry.key]!;
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Color(cat.colorValue),
                            child: Icon(
                              IconData(cat.iconCodePoint,
                                  fontFamily: 'MaterialIcons'),
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                          title: Text(cat.name),
                          trailing: Text(
                            '${entry.value} h',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      );
                    }),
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
