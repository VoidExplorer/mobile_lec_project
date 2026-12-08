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
    setState(() => _habits = list);
  }

  void _addHabitDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Habit'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final text = controller.text;
              if (text.isNotEmpty) {
                await DatabaseHelper.instance.addHabit(text);
                _loadHabits();
              }
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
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
                  trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () async {
                      await DatabaseHelper.instance.deleteHabit(habit.id!);
                      _loadHabits();
                    },
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addHabitDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}
