import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../models/models.dart';
import '../providers/isar_provider.dart';
import '../widgets/habit_card.dart';
import 'habit_creation_screen.dart';

final habitsProvider = StreamProvider<List<Habit>>((ref) async* {
  final isar = ref.watch(isarProvider);
  yield* isar.habits.where().watch(fireImmediately: true);
});

class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitsAsync = ref.watch(habitsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: habitsAsync.when(
        data: (habits) {
          if (habits.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.list_alt, size: 80, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text(
                    "Nenhum hábito rastreado.",
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.only(top: 16, bottom: 80),
            itemCount: habits.length,
            itemBuilder: (context, index) {
              return HabitCard(habit: habits[index]);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text("Erro: $e")),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: "habits_fab",
        backgroundColor: Colors.purpleAccent,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const HabitCreationScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
