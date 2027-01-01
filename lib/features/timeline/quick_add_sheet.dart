import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/date_utils.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/hour_log_repository.dart';

class QuickAddSheet extends ConsumerStatefulWidget {
  final String dateKey;
  final int hour;
  final HourLogWithCategory? existing;

  const QuickAddSheet({
    super.key,
    required this.dateKey,
    required this.hour,
    this.existing,
  });

  @override
  ConsumerState<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends ConsumerState<QuickAddSheet> {
  late final TextEditingController _activityController;
  late final TextEditingController _noteController;
  int? _selectedCategoryId;
  List<String> _recentActivities = [];
  HourLogEntry? _lastHourLog;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _activityController =
        TextEditingController(text: widget.existing?.log.activity ?? '');
    _noteController =
        TextEditingController(text: widget.existing?.log.note ?? '');
    _selectedCategoryId = widget.existing?.category.id;
    _loadSuggestions();
  }

  Future<void> _loadSuggestions() async {
    final repo = ref.read(repositoryProvider);
    final recent = await repo.getRecentActivities();
    final last = await repo.getLastLoggedHourBefore(widget.dateKey, widget.hour);
    if (!mounted) return;
    setState(() {
      _recentActivities = recent;
      _lastHourLog = last;
    });
  }

  @override
  void dispose() {
    _activityController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save(List<Category> categories) async {
    final activity = _activityController.text.trim();
    if (activity.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter what you did')),
      );
      return;
    }
    final catId = _selectedCategoryId ?? categories.first.id;
    setState(() => _saving = true);
    await ref.read(repositoryProvider).upsertHourLog(
          dateKey: widget.dateKey,
          hour: widget.hour,
          activity: activity,
          categoryId: catId,
          note: _noteController.text.trim(),
        );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _sameAsLastHour() async {
    if (_lastHourLog == null) return;
    await ref.read(repositoryProvider).upsertHourLog(
          dateKey: widget.dateKey,
          hour: widget.hour,
          activity: _lastHourLog!.activity,
          categoryId: _lastHourLog!.categoryId,
          note: _lastHourLog!.note,
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(repositoryProvider);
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AppDateUtils.formatHourRange(widget.hour),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (widget.existing != null)
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () async {
                          await repo.deleteHourLog(widget.dateKey, widget.hour);
                          if (context.mounted) Navigator.pop(context);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_lastHourLog != null && widget.existing == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        onPressed: _sameAsLastHour,
                        icon: const Icon(Icons.content_copy),
                        label: Text('Same as last hour (${_lastHourLog!.activity})'),
                      ),
                    ),
                  ),
                TextField(
                  controller: _activityController,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'What did you do?',
                    hintText: 'e.g. Flutter study, Team meeting',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (_recentActivities.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: _recentActivities.map((act) {
                      return ActionChip(
                        label: Text(act),
                        onPressed: () {
                          _activityController.text = act;
                        },
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 14),
                Text('Category', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories.map((cat) {
                    final selected = cat.id == _selectedCategoryId;
                    final color = Color(cat.colorValue);
                    return ChoiceChip(
                      selected: selected,
                      label: Text(cat.name),
                      avatar: Icon(
                        IconData(cat.iconCodePoint, fontFamily: 'MaterialIcons'),
                        size: 18,
                        color: selected ? Colors.white : color,
                      ),
                      selectedColor: color,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : null,
                      ),
                      onSelected: (_) => setState(() => _selectedCategoryId = cat.id),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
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
                    onPressed: _saving || categories.isEmpty
                        ? null
                        : () => _save(categories),
                    child: const Text('Save Hour'),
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
