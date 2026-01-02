import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../providers/mission_provider.dart';
import '../screens/add_mission_dialog.dart';

class MissionCard extends ConsumerWidget {
  final Mission mission;

  const MissionCard({super.key, required this.mission});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Color typeColor;
    int reward;

    switch (mission.type) {
      case MissionType.Main:
        typeColor = Colors.amber; // Gold
        reward = 25;
        break;
      case MissionType.Secondary:
        typeColor = Colors.blueAccent;
        reward = 15;
        break;
      case MissionType.Bonus:
        typeColor = Colors.purpleAccent;
        reward = 10;
        break;
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.white10,
      child: ListTile(
        leading: Icon(
          Icons.star,
          color: mission.isCompleted ? Colors.grey : typeColor,
        ),
        title: Text(
          mission.title,
          style: TextStyle(
            decoration: mission.isCompleted ? TextDecoration.lineThrough : null,
            color: mission.isCompleted ? Colors.grey : Colors.white,
          ),
        ),
        subtitle: Text(
          '${mission.type.name} - ${reward} Coins',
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
              activeColor: typeColor,
              onChanged: (bool? value) {
                ref
                    .read(missionControllerProvider.notifier)
                    .toggleMission(mission);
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
