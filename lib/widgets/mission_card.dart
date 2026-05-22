import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../providers/player_provider.dart';
import '../providers/mission_provider.dart'; // Still needed for delete?
import 'add_mission_dialog.dart';

class MissionCard extends ConsumerWidget {
  final Mission mission;

  const MissionCard({super.key, required this.mission});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Determine visuals based on Rank
    final color = mission.rank.color;
    final reward = mission.xpReward; // or rank based
    final isBoss = mission.isDailyBoss;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.white10,
      shape: isBoss
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Colors.red, width: 2),
            )
          : null,
      child: ListTile(
        leading: Icon(
          isBoss ? Icons.whatshot : Icons.star,
          color: mission.isCompleted
              ? Colors.grey
              : (isBoss ? Colors.red : color),
        ),
        title: Text(
          isBoss ? "🐸 ${mission.title}" : mission.title,
          style: TextStyle(
            decoration: mission.isCompleted ? TextDecoration.lineThrough : null,
            color: mission.isCompleted ? Colors.grey : Colors.white,
            fontWeight: isBoss ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        subtitle: Text(
          'Rank ${mission.rank.name} - ${reward} XP',
          style: TextStyle(
            color: mission.isCompleted ? Colors.grey : Colors.white70,
            fontSize: 12,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Checkbox(
              value: mission.isCompleted,
              activeColor: color,
              onChanged: (bool? value) {
                // Use the new PlayerNotifier logic
                ref
                    .read(playerControllerProvider.notifier)
                    .completeMission(mission);
              },
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.white70),
              onSelected: (value) {
                if (value == 'edit') {
                  showDialog(
                    context: context,
                    builder: (context) =>
                        AddMissionDialog(missionToEdit: mission),
                  );
                } else if (value == 'delete') {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Excluir Missão'),
                      content: Text(
                        'Tem certeza que deseja excluir "${mission.title}"?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancelar'),
                        ),
                        TextButton(
                          onPressed: () {
                            ref
                                .read(missionControllerProvider.notifier)
                                .deleteMission(mission);
                            Navigator.pop(ctx);
                          },
                          child: const Text(
                            'Excluir',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  );
                }
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                const PopupMenuItem<String>(
                  value: 'edit',
                  child: ListTile(
                    leading: Icon(Icons.edit),
                    title: Text('Editar'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'delete',
                  child: ListTile(
                    leading: Icon(Icons.delete, color: Colors.red),
                    title: Text('Excluir', style: TextStyle(color: Colors.red)),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
