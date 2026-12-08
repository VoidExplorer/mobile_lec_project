import 'package:material_ui/material_ui.dart';
import '../db/database_helper.dart';
import '../models/habit.dart';

class HabitsPage extends StatefulWidget {
  const HabitsPage({super.key});

  @override
  State<HabitsPage> createState() => _HabitsPageState();
}

class _HabitsPageState extends State<HabitsPage> {
  List<Habit> _habits = [];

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

  Future<void> _showHabitDialog({Habit? habit}) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _HabitDialog(
        habit: habit,
        onSave: (title) async {
          if (habit == null) {
            await DatabaseHelper.instance.addHabit(title);
          } else {
            await DatabaseHelper.instance.updateHabit(
              Habit(
                id: habit.id,
                title: title,
                isCompleted: habit.isCompleted,
              ),
            );
          }
          await _loadHabits();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Habits')),
      body: _habits.isEmpty
          ? const Center(child: Text('No habits yet'))
          : ListView.builder(
              itemCount: _habits.length,
              itemBuilder: (context, i) {
                final habit = _habits[i];
                return ListTile(
                  leading: Checkbox(
                    value: habit.isCompleted,
                    onChanged: (val) async {
                      habit.isCompleted = val ?? false;
                      await DatabaseHelper.instance.updateHabit(habit);
                      _loadHabits();
                    },
                  ),
                  title: Text(
                    habit.title,
                    style: TextStyle(
                      decoration: habit.isCompleted ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Edit habit',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _showHabitDialog(habit: habit),
                      ),
                      IconButton(
                        tooltip: 'Delete habit',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          await DatabaseHelper.instance.deleteHabit(habit.id!);
                          await _loadHabits();
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showHabitDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _HabitDialog extends StatefulWidget {
  const _HabitDialog({required this.habit, required this.onSave});

  final Habit? habit;
  final Future<void> Function(String title) onSave;

  @override
  State<_HabitDialog> createState() => _HabitDialogState();
}

class _HabitDialogState extends State<_HabitDialog> {
  late final TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.habit?.title ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      await widget.onSave(_controller.text.trim());
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.habit != null;

    return AlertDialog(
      title: Text(isEditing ? 'Edit Habit' : 'Add Habit'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Habit name'),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter a habit name';
            }
            return null;
          },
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
