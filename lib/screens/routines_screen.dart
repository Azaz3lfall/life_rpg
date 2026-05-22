import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/routine_provider.dart';
import 'routine_creation_screen.dart';

class RoutinesScreen extends ConsumerWidget {
  const RoutinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routinesAsync = ref.watch(routinesStreamProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: routinesAsync.when(
        data: (routines) {
          if (routines.isEmpty) {
            return const Center(
              child: Text(
                'Nenhuma rotina configurada.',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: routines.length,
            itemBuilder: (context, index) {
              final routine = routines[index];
              return Card(
                color: const Color(0xFF1E1E1E),
                child: ListTile(
                  leading: const Icon(
                    Icons.access_time,
                    color: Colors.purpleAccent,
                  ),
                  title: Text(
                    routine.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    "${routine.timeOfDay} • ${_formatDays(routine.weekDays)}",
                    style: const TextStyle(color: Colors.white70),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.redAccent),
                    onPressed: () {
                      ref
                          .read(routineControllerProvider.notifier)
                          .deleteRoutine(routine.id);
                    },
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Text('Erro: $err', style: const TextStyle(color: Colors.red)),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: "routines_fab",
        backgroundColor: const Color(0xFFBB86FC),
        child: const Icon(Icons.add, color: Colors.black),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const RoutineCreationScreen()),
          );
        },
      ),
    );
  }

  String _formatDays(List<bool> days) {
    // DateTime.monday = 1.
    // In code we usually map Seg=0 in List if we use index=weekday-1.
    // Standard Isar List often matches user logic.
    // Let's assume index 0 = Monday (Segunda).
    const labels = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];

    // Check if all true
    if (days.every((d) => d)) return "Todos os dias";

    List<String> active = [];
    for (int i = 0; i < days.length; i++) {
      if (i < labels.length && days[i]) active.add(labels[i]);
    }
    return active.isEmpty ? "Nunca" : active.join("-");
  }
}
