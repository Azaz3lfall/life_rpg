import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../providers/isar_provider.dart';
import 'goal_creation_screen.dart';

final goalsProvider = StreamProvider<List<Goal>>((ref) async* {
  final isar = ref.watch(isarProvider);
  yield* isar.goals.where().watch(fireImmediately: true);
});

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(goalsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: goalsAsync.when(
        data: (goals) {
          if (goals.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.flag, size: 80, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text(
                    "Nenhuma meta épica.",
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.only(top: 16, bottom: 80),
            itemCount: goals.length,
            itemBuilder: (context, index) {
              final goal = goals[index];
              return _buildGoalCard(context, goal);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text("Erro: $e")),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: "goals_fab",
        backgroundColor: Colors.amber,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const GoalCreationScreen()),
          );
        },
        child: const Icon(Icons.add, color: Colors.black),
      ),
    );
  }

  Widget _buildGoalCard(BuildContext context, Goal goal) {
    // Calculo de progresso baseado em missões completadas ligadas a esta meta?
    // Por enquanto, placeholder ou manual. O model Goal tem targetValue, mas current value?
    // Vamos assumir que o progresso é manual ou derivado.
    // O model Goal NÃO TEM currentValue explicitamente no snippet que vi?
    // Vou checar models.dart depois se precisar, mas assumo 0 por hora ou uso um getter se existir.
    // Olhando models.dart: Goal tem `currentValue` (double).

    final progress = (goal.currentValue / goal.targetValue).clamp(0.0, 1.0);
    final percent = (progress * 100).toInt();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: const Color(0xFF1E1E1E),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.amber.withOpacity(0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.flag, color: Colors.amber, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    goal.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                Text(
                  goal.deadline != null
                      ? DateFormat('dd/MM/yyyy').format(goal.deadline!)
                      : 'Sem Prazo',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "$percent% Concluído",
                  style: const TextStyle(color: Colors.white70),
                ),
                Text(
                  "${goal.currentValue.toInt()} / ${goal.targetValue.toInt()}",
                  style: const TextStyle(color: Colors.amber),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.grey[800],
                color: Colors.amber,
                minHeight: 8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
