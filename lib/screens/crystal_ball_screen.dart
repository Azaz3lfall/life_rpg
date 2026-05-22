import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:isar/isar.dart';
import 'package:showcaseview/showcaseview.dart';
import 'dashboard_screen.dart';
import '../models/models.dart';
import '../providers/isar_provider.dart';

// Helper class for UI
class ProjectedMission {
  final String title;
  final DateTime date;
  final String origin; // "Hábito" or "Rotina"
  final String? timeOfDay;

  ProjectedMission({
    required this.title,
    required this.date,
    required this.origin,
    this.timeOfDay,
  });
}

final projectionProvider = FutureProvider<List<ProjectedMission>>((ref) async {
  final isar = ref.watch(isarProvider);
  final habits = await isar.habits
      .filter()
      .typeEqualTo(HabitType.Build)
      .findAll();
  final routines = await isar.routines.where().findAll();

  final List<ProjectedMission> projections = [];
  final today = DateTime.now();

  // Project next 7 days
  for (int i = 0; i < 7; i++) {
    final date = today.add(
      Duration(days: i),
    ); // Include today? Maybe start i=1 for tomorrow?
    // User requested "Missões futuras" and "pendentes".
    // If i=0 (today), we show what is scheduled.

    final weekDayIndex = date.weekday - 1; // 0=Mon, 6=Sun

    // 1. Habits
    for (final habit in habits) {
      if (weekDayIndex < habit.weekDays.length &&
          habit.weekDays[weekDayIndex]) {
        projections.add(
          ProjectedMission(title: habit.title, date: date, origin: "Hábito"),
        );
      }
    }

    // 2. Routines
    for (final routine in routines) {
      if (weekDayIndex < routine.weekDays.length &&
          routine.weekDays[weekDayIndex]) {
        projections.add(
          ProjectedMission(
            title: routine.title,
            date: date,
            origin: "Rotina",
            timeOfDay: routine.timeOfDay,
          ),
        );
      }
    }
  }

  // Sort by Date then Time
  projections.sort((a, b) {
    final dateCmp = a.date.compareTo(b.date);
    if (dateCmp != 0) return dateCmp;
    if (a.timeOfDay != null && b.timeOfDay != null) {
      return a.timeOfDay!.compareTo(b.timeOfDay!);
    }
    return 0;
  });

  return projections;
});

class CrystalBallScreen extends ConsumerStatefulWidget {
  const CrystalBallScreen({super.key});

  @override
  ConsumerState<CrystalBallScreen> createState() => _CrystalBallScreenState();
}

class _CrystalBallScreenState extends ConsumerState<CrystalBallScreen> {
  final GlobalKey _keyList = GlobalKey();
  bool _tutorialChecked = false;

  void _checkTutorial(BuildContext context) async {
    final isar = ref.read(isarProvider);
    final settings = await isar.appSettings.where().findFirst();
    if (settings != null &&
        !settings.tutorialCrystalBallSeen &&
        context.mounted) {
      ShowCaseWidget.of(context).startShowCase([_keyList]);
    }
  }

  void _completeTutorial() async {
    final isar = ref.read(isarProvider);
    var settings = await isar.appSettings.where().findFirst();
    if (settings != null) {
      settings.tutorialCrystalBallSeen = true;
      await isar.writeTxn(() async {
        await isar.appSettings.put(settings);
      });
    }

    if (mounted) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("🎓 Treinamento Completo!"),
          content: const Text(
            "Você dominou todas as ferramentas da Base de Operações.\n\nAgora é com você, Caçador.\nEstou de olho.",
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const DashboardScreen()),
                  (Route<dynamic> route) => false,
                );
              },
              child: const Text("Iniciar Caçada"),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final projectionAsync = ref.watch(projectionProvider);

    return ShowCaseWidget(
      onFinish: _completeTutorial,
      builder: (context) {
        if (!_tutorialChecked) {
          _tutorialChecked = true;
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _checkTutorial(context),
          );
        }

        return Scaffold(
          backgroundColor: const Color(
            0xFF150B2B,
          ), // Deep magically purple/dark
          appBar: AppBar(
            title: const Text(
              "Bola de Cristal",
              style: TextStyle(fontFamily: 'Cinzel', color: Colors.cyanAccent),
            ),
            backgroundColor: Colors.transparent,
            iconTheme: const IconThemeData(color: Colors.cyanAccent),
          ),
          body: projectionAsync.when(
            data: (projections) {
              if (projections.isEmpty) {
                return const Center(
                  child: Text(
                    "O futuro é incerto...",
                    style: TextStyle(color: Colors.white54),
                  ),
                );
              }

              // Group by Date
              // We can use a ListView with headers
              return Showcase(
                key: _keyList,
                title: 'Previsão do Futuro',
                description:
                    'Aqui você vê missões geradas por seus Hábitos e Rotinas para os próximos 7 dias.\nPlaneje-se.',
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: projections.length,
                  itemBuilder: (context, index) {
                    final mission = projections[index];
                    final isNewSection =
                        index == 0 ||
                        !DateUtils.isSameDay(
                          projections[index - 1].date,
                          mission.date,
                        );

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isNewSection) ...[
                          const SizedBox(height: 16),
                          Text(
                            DateFormat(
                              'EEEE, d MMMM',
                              'pt_BR',
                            ).format(mission.date).toUpperCase(),
                            style: const TextStyle(
                              color: Colors.cyanAccent,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const Divider(
                            color: Colors.cyanAccent,
                            thickness: 0.5,
                          ),
                        ],
                        _buildProjectionCard(mission),
                      ],
                    );
                  },
                ),
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(color: Colors.cyanAccent),
            ),
            error: (err, stack) => Center(child: Text("A visão falhou: $err")),
          ),
        );
      },
    );
  }

  Widget _buildProjectionCard(ProjectedMission mission) {
    return Card(
      color: Colors.white.withOpacity(0.05),
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          mission.origin == 'Rotina' ? Icons.access_time : Icons.repeat,
          color: mission.origin == 'Rotina'
              ? Colors.purpleAccent
              : Colors.tealAccent,
        ),
        title: Text(mission.title, style: const TextStyle(color: Colors.white)),
        subtitle: mission.timeOfDay != null
            ? Text(
                "Horário: ${mission.timeOfDay}",
                style: const TextStyle(color: Colors.white54),
              )
            : null,
        trailing: Text(
          mission.origin,
          style: const TextStyle(color: Colors.grey, fontSize: 10),
        ),
      ),
    );
  }
}
