import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'isar_provider.dart';
import '../models/models.dart';

// Stream of missions for the specified date (defaults to today if not filtered, but let's assume all for now or filter by date)
// For MVP Phase 1/2, let's just show all missions for today.
// 1. MAIN LIST: All Incomplete OR Completed Today
final missionsStreamProvider = StreamProvider<List<Mission>>((ref) async* {
  final isar = ref.watch(isarProvider);

  final now = DateTime.now();
  final startOfDay = DateTime(now.year, now.month, now.day);
  final endOfDay = startOfDay.add(const Duration(days: 1));

  // Query: (IsCompleted == false) OR (IsCompleted == true AND Date == Today)
  // Note: Isar filters are top-level AND. We need grouping for OR.
  yield* isar.missions
      .filter()
      .isCompletedEqualTo(false)
      .or()
      .group(
        (q) =>
            q.isCompletedEqualTo(true).and().dateBetween(startOfDay, endOfDay),
      )
      .watch(fireImmediately: true);
});

// 2. HISTORY LIST: Completed BEFORE Today
final missionHistoryProvider = StreamProvider<List<Mission>>((ref) async* {
  final isar = ref.watch(isarProvider);

  final now = DateTime.now();
  final startOfDay = DateTime(now.year, now.month, now.day);

  yield* isar.missions
      .filter()
      .isCompletedEqualTo(true)
      .and()
      .dateLessThan(startOfDay)
      .sortByDateDesc() // Show newest history first
      .watch(fireImmediately: true);
});

class MissionNotifier extends StateNotifier<AsyncValue<void>> {
  final Isar isar;

  MissionNotifier(this.isar) : super(const AsyncData(null));

  Future<void> addMission(String title, int xpReward) async {
    final newMission = Mission()
      ..title = title
      ..xpReward = xpReward
      ..date = DateTime.now()
      ..isCompleted = false;

    await isar.writeTxn(() async {
      await isar.missions.put(newMission);
    });
  }

  Future<void> toggleMission(Mission mission) async {
    await isar.writeTxn(() async {
      final wasCompleted = mission.isCompleted;
      mission.isCompleted = !mission.isCompleted;

      // Se completou (estava false, virou true)
      if (!wasCompleted && mission.isCompleted) {
        final player = await isar.players.where().findFirst();

        if (player != null) {
          // Recompensa baseada na missão
          int coinsReward = 10; // Valor fixo ou poderia vir do Hábito

          player.coins += coinsReward;
          player.currentXP += mission.xpReward.toDouble();

          // Verifica Level UP
          if (player.currentXP >= player.xpToNextLevel) {
            player.currentXP -= player.xpToNextLevel;
            player.level++;
          }

          await isar.players.put(player);
        }
      }

      // Se desmarcou (undo), poderíamos retirar XP, mas vamos manter simples por enquanto
      // para evitar saldo negativo complexo.

      await isar.missions.put(mission);
    });
  }

  Future<void> deleteMission(Mission mission) async {
    await isar.writeTxn(() async {
      await isar.missions.delete(mission.id);
    });
  }

  Future<void> editMission(Mission mission) async {
    await isar.writeTxn(() async {
      await isar.missions.put(mission);
    });
  }
}

final missionControllerProvider =
    StateNotifierProvider<MissionNotifier, AsyncValue<void>>((ref) {
      final isar = ref.watch(isarProvider);
      return MissionNotifier(isar);
    });
