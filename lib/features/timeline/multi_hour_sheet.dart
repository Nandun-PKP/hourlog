import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/date_utils.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/hour_log_repository.dart';

class MultiHourSheet extends ConsumerStatefulWidget {
  final String dateKey;

  const MultiHourSheet({super.key, required this.dateKey});

  @override
  ConsumerState<MultiHourSheet> createState() => _MultiHourSheetState();
}

class _MultiHourSheetState extends ConsumerState<MultiHourSheet> {
  int _startHour = 0;
  int _endHour = 6;
  final _activityController = TextEditingController();
  final _noteController = TextEditingController();
  int? _selectedCategoryId;

  @override
  void dispose() {
    _activityController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  List<int> _selectedHours() {
    final hours = <int>[];
    if (_startHour <= _endHour) {
      for (int h = _startHour; h <= _endHour; h++) {
        hours.add(h);
      }
    } else {
      for (int h = _startHour; h < 24; h++) {
        hours.add(h);
      }
      for (int h = 0; h <= _endHour; h++) {
        hours.add(h);
      }
    }
    return hours;
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(repositoryProvider);
    final hours = _selectedHours();

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: StreamBuilder<List<Category>>(
        stream: repo.watchCategories(),
        builder: (context, snapshot) {
          final categories = snapshot.data ?? [];
          if (categories.isNotEmpty && _selectedCategoryId == null) {
            _selectedCategoryId = categories.first.id;
          }

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fill Multiple Hours',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: _startHour,
                        decoration: const InputDecoration(
                          labelText: 'From',
                          border: OutlineInputBorder(),
                        ),
                        items: List.generate(
                          24,
                          (h) => DropdownMenuItem(
                            value: h,
                            child: Text(AppDateUtils.formatHour(h)),
                          ),
                        ),
                        onChanged: (v) => setState(() => _startHour = v ?? 0),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: _endHour,
                        decoration: const InputDecoration(
                          labelText: 'To (inclusive)',
                          border: OutlineInputBorder(),
                        ),
                        items: List.generate(
                          24,
                          (h) => DropdownMenuItem(
                            value: h,
                            child: Text(AppDateUtils.formatHour(h)),
                          ),
                        ),
                        onChanged: (v) => setState(() => _endHour = v ?? 6),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Selected: ${hours.length} hour(s)',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _activityController,
                  decoration: const InputDecoration(
                    labelText: 'Activity (e.g. Sleep, Deep Work)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories.map((cat) {
                    final selected = cat.id == _selectedCategoryId;
                    final color = Color(cat.colorValue);
                    return ChoiceChip(
                      selected: selected,
                      label: Text(cat.name),
                      selectedColor: color,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : null,
                      ),
                      onSelected: (_) => setState(() => _selectedCategoryId = cat.id),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _noteController,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: categories.isEmpty
                        ? null
                        : () async {
                            final act = _activityController.text.trim();
                            if (act.isEmpty) return;
                            await repo.upsertMultipleHours(
                              dateKey: widget.dateKey,
                              hours: hours,
                              activity: act,
                              categoryId: _selectedCategoryId!,
                              note: _noteController.text.trim(),
                            );
                            if (context.mounted) Navigator.pop(context);
                          },
                    child: Text('Save ${hours.length} Hours'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
