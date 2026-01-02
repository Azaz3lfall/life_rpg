import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../providers/mission_provider.dart';

class MissionHistoryScreen extends ConsumerWidget {
  const MissionHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(missionHistoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Histórico de Missões')),
      body: historyAsync.when(
        data: (missions) {
          if (missions.isEmpty) {
            return const Center(
              child: Text('Nenhuma missão antiga concluída.'),
            );
          }

          return ListView.builder(
            itemCount: missions.length,
            itemBuilder: (context, index) {
              final mission = missions[index];
              return Card(
                color: Colors.white10,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: const Icon(
                    Icons.check_circle,
                    color: Colors.greenAccent,
                  ),
                  title: Text(
                    mission.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      decoration: TextDecoration.lineThrough,
                      color: Colors.white54,
                    ),
                  ),
                  subtitle: Text(
                    'Concluída em: ${DateFormat('dd/MM/yyyy HH:mm').format(mission.date)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Erro: $e')),
      ),
    );
  }
}
