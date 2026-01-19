import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dungeon_model.dart';
import '../providers/dungeon_provider.dart';
import '../providers/player_provider.dart';

class ActiveDungeonScreen extends ConsumerWidget {
  final Dungeon dungeon;

  const ActiveDungeonScreen({super.key, required this.dungeon});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final missions = dungeon.missions.toList(); // Assuming loaded
    final completedCount = missions.where((m) => m.isCompleted).length;
    final totalCount = missions.length;
    final progress = totalCount == 0 ? 0.0 : completedCount / totalCount;

    return Scaffold(
      backgroundColor: const Color(0xFF0F0505), // Dark Red/Black theme
      appBar: AppBar(
        title: Text(
          dungeon.name.toUpperCase(),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
            color: Colors.redAccent,
          ),
        ),
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        actions: [
          TextButton.icon(
            onPressed: () {
              // Confirm retreat
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text("Fugir da Dungeon?"),
                  content: const Text(
                    "Você perderá o progresso e a recompensa final. O covarde nunca vence!",
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("Ficar"),
                    ),
                    TextButton(
                      onPressed: () {
                        ref
                            .read(dungeonNotifierProvider.notifier)
                            .abandonDungeon(dungeon);
                        Navigator.pop(context); // Close dialog
                        Navigator.pop(context); // Close screen
                      },
                      child: const Text(
                        "Fugir (Covarde)",
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
            },
            icon: const Icon(Icons.exit_to_app, color: Colors.grey),
            label: const Text("Recuar", style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
      body: Column(
        children: [
          // 1. BOSS HP / PROGRESS BAR
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.red.withOpacity(0.2), Colors.transparent],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "PROGRESSO DA RAID",
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      "${(progress * 100).toInt()}%",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 15,
                    backgroundColor: Colors.red.withOpacity(0.1),
                    color: Colors.redAccent,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  "$completedCount / $totalCount Mobs Derrotados",
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),

          // 2. MISSION LIST (Mobs)
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: missions.length,
              itemBuilder: (context, index) {
                final mission = missions[index];
                final isDone = mission.isCompleted;

                return Opacity(
                  opacity: isDone ? 0.5 : 1.0,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: isDone ? Colors.black26 : const Color(0xFF1E1E1E),
                      border: Border.all(
                        color: isDone
                            ? Colors.grey
                            : Colors.redAccent.withOpacity(0.5),
                        width: isDone ? 1 : 2,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDone
                              ? Colors.transparent
                              : Colors.red.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isDone
                              ? Icons.dangerous
                              : Icons.bug_report, // Skull for dead mob
                          color: isDone ? Colors.grey : Colors.redAccent,
                        ),
                      ),
                      title: Text(
                        mission.title,
                        style: TextStyle(
                          color: isDone ? Colors.grey : Colors.white,
                          decoration: isDone
                              ? TextDecoration.lineThrough
                              : null,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        "Rank ${mission.rank.name}",
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      trailing: isDone
                          ? const Icon(Icons.check, color: Colors.green)
                          : ElevatedButton(
                              onPressed: () async {
                                final notifier = ref.read(
                                  playerControllerProvider.notifier,
                                );
                                await notifier.completeMission(mission);
                                // Check dungeon completion
                                await ref
                                    .read(dungeonNotifierProvider.notifier)
                                    .checkDungeonCompletion(dungeon);

                                if (dungeon.isCompleted) {
                                  // Show Victory Dialog
                                  showDialog(
                                    context: context,
                                    barrierDismissible: false,
                                    builder: (_) => AlertDialog(
                                      backgroundColor: const Color(0xFF1E1E1E),
                                      title: const Text(
                                        "DUNGEON CLEARED! 🏆",
                                        style: TextStyle(color: Colors.amber),
                                      ),
                                      content: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Text(
                                            "Você limpou a área e derrotou todos os mobs!",
                                            style: TextStyle(
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(height: 20),
                                          const Icon(
                                            Icons.star,
                                            size: 50,
                                            color: Colors.amber,
                                          ),
                                          const SizedBox(height: 10),
                                          Text(
                                            "+${dungeon.xpReward} XP Bônus",
                                            style: const TextStyle(
                                              color: Colors.purpleAccent,
                                            ),
                                          ),
                                          const Text(
                                            "+1 Baú de Dungeon",
                                            style: TextStyle(
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () {
                                            Navigator.pop(context); // Dialog
                                            Navigator.pop(context); // Screen
                                          },
                                          child: const Text(
                                            "Resgatar Recompensas",
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.redAccent,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text("ATACAR"),
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
