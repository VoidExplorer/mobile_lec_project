import 'package:material_ui/material_ui.dart';
import '../db/database_helper.dart';
import '../models/habit.dart';
import '../services/notification_service.dart';

enum _HabitFilter { all, completed, notDone }

class HabitsPage extends StatefulWidget {
  const HabitsPage({super.key});

  @override
  State<HabitsPage> createState() => _HabitsPageState();
}

class _HabitsPageState extends State<HabitsPage> {
  List<Habit> _habits = [];
  String _searchQuery = '';
  _HabitFilter _selectedFilter = _HabitFilter.all;

  List<Habit> get _filteredHabits {
    final query = _searchQuery.trim().toLowerCase();
    return _habits.where((habit) {
      final matchesQuery = habit.title.toLowerCase().contains(query);
      final matchesFilter = switch (_selectedFilter) {
        _HabitFilter.all => true,
        _HabitFilter.completed => habit.isCompleted,
        _HabitFilter.notDone => !habit.isCompleted,
      };
      return matchesQuery && matchesFilter;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadHabits();
  }

  Future<void> _loadHabits() async {
    final list = await DatabaseHelper.instance.getHabits();
    if (!mounted) return;
    setState(() => _habits = list);
  }

  String _formatTime(BuildContext context, int hour, int minute) {
    return TimeOfDay(hour: hour, minute: minute).format(context);
  }

  Future<void> _showHabitDialog({Habit? habit}) async {
    Habit? savedHabit;
    bool? scheduled;

    await showDialog<void>(
      context: context,
      builder: (_) => _HabitDialog(
        habit: habit,
        onSave: (updated) async {
          if (habit == null) {
            savedHabit = await DatabaseHelper.instance.addHabit(updated);
          } else {
            savedHabit = updated;
            await DatabaseHelper.instance.updateHabit(savedHabit!);
          }
          scheduled = await NotificationService.instance.scheduleHabitReminder(
            savedHabit!,
          );
          await _loadHabits();
        },
      ),
    );

    if (!mounted || savedHabit == null || !savedHabit!.hasReminder) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    final timeText = _formatTime(
      context,
      savedHabit!.reminderHour!,
      savedHabit!.reminderMinute!,
    );
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          (scheduled ?? false)
              ? 'Reminder set for $timeText • ${savedHabit!.formatDaysLabel()}'
              : 'Habit saved, but notifications are unavailable or disabled.',
        ),
      ),
    );
  }

  Future<void> _toggleReminder(Habit habit) async {
    if (habit.reminderHour == null || habit.reminderMinute == null) {
      await _showHabitDialog(habit: habit);
      return;
    }

    final updated = habit.copyWith(reminderEnabled: !habit.reminderEnabled);
    await DatabaseHelper.instance.updateHabit(updated);
    final scheduled = await NotificationService.instance.scheduleHabitReminder(
      updated,
    );
    await _loadHabits();

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    if (updated.hasReminder) {
      final timeText = _formatTime(
        context,
        updated.reminderHour!,
        updated.reminderMinute!,
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            scheduled
                ? 'Reminder enabled for $timeText • ${updated.formatDaysLabel()}'
                : 'Notifications are unavailable or disabled.',
          ),
        ),
      );
    } else {
      messenger.showSnackBar(
        const SnackBar(content: Text('Reminder turned off')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibleHabits = _filteredHabits;

    return Scaffold(
      appBar: AppBar(title: const Text('Habits')),
      body: _habits.isEmpty
          ? const Center(child: Text('No habits yet'))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: TextField(
                    decoration: InputDecoration(
                      labelText: 'Search habits',
                      hintText: 'Type a habit name',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchQuery.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                setState(() => _searchQuery = '');
                              },
                              icon: const Icon(Icons.clear),
                            ),
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      setState(() => _searchQuery = value);
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      children: [
                        _buildFilterChip(_HabitFilter.all, 'All'),
                        _buildFilterChip(_HabitFilter.completed, 'Completed'),
                        _buildFilterChip(_HabitFilter.notDone, 'Not done'),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: visibleHabits.isEmpty
                      ? Center(
                          child: Text(
                            _searchQuery.trim().isEmpty
                                ? 'No habits in this filter'
                                : 'No habits match your search',
                          ),
                        )
                      : ListView.builder(
                          itemCount: visibleHabits.length,
                          itemBuilder: (context, i) {
                            final habit = visibleHabits[i];
                            final hasReminder = habit.hasReminder;
                            final subtitleText = hasReminder
                                ? '${_formatTime(context, habit.reminderHour!, habit.reminderMinute!)} • ${habit.formatDaysLabel()}'
                                : 'No reminder';

                            return ListTile(
                              onTap: () => _showHabitDialog(habit: habit),
                              leading: Checkbox(
                                value: habit.isCompleted,
                                onChanged: (val) async {
                                  habit.isCompleted = val ?? false;
                                  await DatabaseHelper.instance.updateHabit(habit);
                                  await _loadHabits();
                                },
                              ),
                              title: Text(
                                habit.title,
                                style: TextStyle(
                                  decoration: habit.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              subtitle: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    hasReminder
                                        ? Icons.notifications_active_outlined
                                        : Icons.notifications_off_outlined,
                                    size: 14,
                                    color: hasReminder
                                        ? Theme.of(context).colorScheme.primary
                                        : Theme.of(context).colorScheme.outline,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      subtitleText,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: hasReminder
                                        ? 'Turn off reminder'
                                        : 'Set reminder',
                                    icon: Icon(
                                      hasReminder
                                          ? Icons.notifications_active
                                          : Icons.notifications_none,
                                      color: hasReminder
                                          ? Theme.of(context).colorScheme.primary
                                          : null,
                                    ),
                                    onPressed: () => _toggleReminder(habit),
                                  ),
                                  IconButton(
                                    tooltip: 'Edit habit',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => _showHabitDialog(habit: habit),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete habit',
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () async {
                                      final id = habit.id;
                                      if (id != null) {
                                        await NotificationService.instance
                                            .cancelHabitReminder(id);
                                        await DatabaseHelper.instance
                                            .deleteHabit(id);
                                      }
                                      await _loadHabits();
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add habit',
        onPressed: () => _showHabitDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildFilterChip(_HabitFilter filter, String label) {
    return FilterChip(
      label: Text(label),
      selected: _selectedFilter == filter,
      onSelected: (_) {
        setState(() => _selectedFilter = filter);
      },
    );
  }
}

class _HabitDialog extends StatefulWidget {
  const _HabitDialog({required this.habit, required this.onSave});

  final Habit? habit;
  final Future<void> Function(Habit habit) onSave;

  @override
  State<_HabitDialog> createState() => _HabitDialogState();
}

class _HabitDialogState extends State<_HabitDialog> {
  static const _dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  late final TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();
  late bool _reminderEnabled;
  late TimeOfDay _selectedTime;
  late Set<int> _selectedDays;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.habit;
    _controller = TextEditingController(text: existing?.title ?? '');
    // Default new habits to ask for a reminder at 9:00 AM daily.
    _reminderEnabled = existing?.reminderEnabled ?? true;
    _selectedTime = TimeOfDay(
      hour: existing?.reminderHour ?? 9,
      minute: existing?.reminderMinute ?? 0,
    );
    _selectedDays = Set<int>.from(existing?.reminderDays ?? Habit.allDays);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && mounted) {
      setState(() => _selectedTime = picked);
    }
  }

  void _toggleDay(int weekday) {
    setState(() {
      if (_selectedDays.contains(weekday)) {
        if (_selectedDays.length > 1) {
          _selectedDays.remove(weekday);
        }
      } else {
        _selectedDays.add(weekday);
      }
    });
  }

  String _daysSummary() {
    return Habit(
      title: '',
      reminderDays: _selectedDays.toList(),
    ).formatDaysLabel();
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    final existing = widget.habit;
    final days = _selectedDays.toList()..sort();
    final updated = Habit(
      id: existing?.id,
      title: _controller.text.trim(),
      isCompleted: existing?.isCompleted ?? false,
      reminderEnabled: _reminderEnabled,
      reminderHour: _reminderEnabled
          ? _selectedTime.hour
          : existing?.reminderHour,
      reminderMinute: _reminderEnabled
          ? _selectedTime.minute
          : existing?.reminderMinute,
      reminderDays: days,
    );

    setState(() => _isSaving = true);
    try {
      await widget.onSave(updated);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.habit != null;
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: Text(isEditing ? 'Edit Habit' : 'Add Habit'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _controller,
                autofocus: !isEditing,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Habit name',
                  hintText: 'e.g. Drink 2L Water',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a habit name';
                  }
                  return null;
                },
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Remind me'),
                subtitle: const Text('Send a notification for this habit'),
                value: _reminderEnabled,
                onChanged: _isSaving
                    ? null
                    : (val) => setState(() => _reminderEnabled = val),
              ),
              if (_reminderEnabled) ...[
                const SizedBox(height: 4),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: colorScheme.outlineVariant),
                  ),
                  leading: const Icon(Icons.alarm),
                  title: const Text('Reminder time'),
                  trailing: Text(
                    _selectedTime.format(context),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  onTap: _isSaving ? null : _pickTime,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Repeat',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    Text(
                      _daysSummary(),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: List.generate(7, (index) {
                    final weekday = index + 1;
                    final selected = _selectedDays.contains(weekday);
                    return FilterChip(
                      label: Text(_dayLabels[index]),
                      selected: selected,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onSelected: _isSaving ? null : (_) => _toggleDay(weekday),
                    );
                  }),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          child: Text(isEditing ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}
