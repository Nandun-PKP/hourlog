import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/date_utils.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/hour_log_repository.dart';

class CalendarSearchScreen extends ConsumerStatefulWidget {
  const CalendarSearchScreen({super.key});

  @override
  ConsumerState<CalendarSearchScreen> createState() =>
      _CalendarSearchScreenState();
}

class _CalendarSearchScreenState extends ConsumerState<CalendarSearchScreen> {
  String _query = '';
  int? _filterCategoryId;
  DateTime? _filterDate;

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(repositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search & Calendar'),
        actions: [
          IconButton(
            tooltip: 'Pick a date',
            icon: const Icon(Icons.calendar_month),
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _filterDate ?? DateTime.now(),
                firstDate: DateTime(2020),
                lastDate: DateTime(2035),
              );
              if (picked != null) {
                setState(() => _filterDate = picked);
              }
            },
          ),
          if (_filterDate != null)
            IconButton(
              tooltip: 'Clear date',
              icon: const Icon(Icons.clear),
              onPressed: () => setState(() => _filterDate = null),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search activity or note...',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v.toLowerCase()),
            ),
          ),
          StreamBuilder<List<Category>>(
            stream: repo.watchCategories(),
            builder: (context, catSnap) {
              final cats = catSnap.data ?? [];
              return SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: const Text('All'),
                        selected: _filterCategoryId == null,
                        onSelected: (_) =>
                            setState(() => _filterCategoryId = null),
                      ),
                    ),
                    ...cats.map((c) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(c.name),
                            selected: _filterCategoryId == c.id,
                            onSelected: (_) => setState(() {
                              _filterCategoryId =
                                  _filterCategoryId == c.id ? null : c.id;
                            }),
                          ),
                        )),
                  ],
                ),
              );
            },
          ),
          if (_filterDate != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Filtered date: ${AppDateUtils.formatDisplayDate(_filterDate!)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: FutureBuilder<List<HourLogWithCategory>>(
              future: repo.getAllLogs(),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final filtered = snap.data!.where((item) {
                  if (_filterCategoryId != null &&
                      item.category.id != _filterCategoryId) {
                    return false;
                  }
                  if (_filterDate != null &&
                      item.log.dateKey !=
                          AppDateUtils.toDateKey(_filterDate!)) {
                    return false;
                  }
                  if (_query.isNotEmpty) {
                    final matchAct =
                        item.log.activity.toLowerCase().contains(_query);
                    final matchNote =
                        item.log.note.toLowerCase().contains(_query);
                    if (!matchAct && !matchNote) return false;
                  }
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(child: Text('No matching logs found.'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: filtered.length,
                  itemBuilder: (context, i) {
                    final item = filtered[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Color(item.category.colorValue),
                          child: Icon(
                            IconData(item.category.iconCodePoint,
                                fontFamily: 'MaterialIcons'),
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                        title: Text(item.log.activity),
                        subtitle: Text(
                          '${item.log.dateKey} • ${AppDateUtils.formatHourRange(item.log.hour)} • ${item.category.name}',
                        ),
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
