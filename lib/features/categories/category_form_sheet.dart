import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/default_categories.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/hour_log_repository.dart';

class CategoryFormSheet extends ConsumerStatefulWidget {
  final Category? existing;

  const CategoryFormSheet({super.key, this.existing});

  @override
  ConsumerState<CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends ConsumerState<CategoryFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _goalController;
  late Color _selectedColor;
  late IconData _selectedIcon;
  late CategoryType _selectedType;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _goalController = TextEditingController(
        text: (widget.existing?.dailyGoalHours ?? 0).toString());
    _selectedColor = widget.existing != null
        ? Color(widget.existing!.colorValue)
        : availableCategoryColors.first;
    _selectedIcon = widget.existing != null
        ? IconData(widget.existing!.iconCodePoint, fontFamily: 'MaterialIcons')
        : availableCategoryIcons.first;
    _selectedType = widget.existing != null
        ? CategoryType.values[widget.existing!.type]
        : CategoryType.productive;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _goalController.dispose();
    super.dispose();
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
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.existing == null ? 'New Category' : 'Edit Category',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Category Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _goalController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Daily Goal (hours, 0 = no goal)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Text('Type', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 6),
            SegmentedButton<CategoryType>(
              segments: CategoryType.values
                  .map((t) => ButtonSegment(value: t, label: Text(t.label)))
                  .toList(),
              selected: {_selectedType},
              onSelectionChanged: (s) => setState(() => _selectedType = s.first),
            ),
            const SizedBox(height: 12),
            Text('Color', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: availableCategoryColors.map((c) {
                final selected = c.value == _selectedColor.value;
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = c),
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: c,
                    child: selected
                        ? const Icon(Icons.check, color: Colors.white, size: 18)
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Text('Icon', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: availableCategoryIcons.map((icon) {
                final selected = icon.codePoint == _selectedIcon.codePoint;
                return IconButton.filledTonal(
                  isSelected: selected,
                  onPressed: () => setState(() => _selectedIcon = icon),
                  icon: Icon(icon),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: () async {
                  final name = _nameController.text.trim();
                  if (name.isEmpty) return;
                  final goal = int.tryParse(_goalController.text.trim()) ?? 0;

                  if (widget.existing == null) {
                    await repo.addCategory(
                      name: name,
                      colorValue: _selectedColor.value,
                      iconCodePoint: _selectedIcon.codePoint,
                      type: _selectedType.index,
                      dailyGoalHours: goal,
                    );
                  } else {
                    await repo.updateCategory(
                      widget.existing!.copyWith(
                        name: name,
                        colorValue: _selectedColor.value,
                        iconCodePoint: _selectedIcon.codePoint,
                        type: _selectedType.index,
                        dailyGoalHours: goal,
                      ),
                    );
                  }
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('Save Category'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
