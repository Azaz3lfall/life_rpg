import 'package:flutter/material.dart';

import '../data/predefined_habits.dart';

class PredefinedHabitsDialog extends StatelessWidget {
  final Function(PredefinedHabitTemplate) onSelect;

  const PredefinedHabitsDialog({super.key, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF1E1E1E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: DefaultTabController(
        length: 2,
        child: SizedBox(
          height: 600,
          child: Column(
            children: [
              const TabBar(
                indicatorColor: Colors.purpleAccent,
                labelColor: Colors.purpleAccent,
                unselectedLabelColor: Colors.grey,
                tabs: [
                  Tab(text: "Napoleon Hill"),
                  Tab(text: "Hábitos Mestres"),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _buildList(context, napoleonHillHabits),
                    _buildList(context, masterHabits),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    "Cancelar",
                    style: TextStyle(color: Colors.redAccent),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    List<PredefinedHabitTemplate> habits,
  ) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: habits.length,
      itemBuilder: (context, index) {
        final habit = habits[index];
        return Card(
          color: Colors.white.withOpacity(0.05),
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            title: Text(
              habit.title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              habit.description,
              style: const TextStyle(color: Colors.white70),
            ),
            trailing: const Icon(
              Icons.arrow_forward_ios,
              color: Colors.purpleAccent,
              size: 16,
            ),
            onTap: () {
              onSelect(habit);
              Navigator.pop(context);
            },
          ),
        );
      },
    );
  }
}
