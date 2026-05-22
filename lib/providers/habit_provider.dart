import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'isar_provider.dart';
import '../models/models.dart';
import 'player_provider.dart';

final habitsStreamProvider = StreamProvider<List<Habit>>((ref) async* {
  final isar = ref.watch(isarProvider);
  yield* isar.habits.where().findAll().asStream();
  yield* isar.habits.where().watch(fireImmediately: true);
});

class HabitNotifier extends StateNotifier<AsyncValue<void>> {
  final Isar isar;
  final PlayerNotifier playerNotifier;

  HabitNotifier(this.isar, this.playerNotifier) : super(const AsyncData(null));

  Future<void> addHabit({
    required String title,
    required bool isPositive,
    int xpReward = 10,
    int xpPenalty = 20,
    String? triggerText,
    List<bool>? weekDays,
  }) async {
    final newHabit = Habit()
      ..title = title
      ..type = isPositive ? HabitType.Build : HabitType.Quit
      ..xpReward = xpReward
      ..hpPenalty =
          xpPenalty // Mapeando XP Penalty para HP Penalty (futuro)
      // ..weekDays = weekDays // Removido do modelo simples
      // ..currentStreak = 0 // Removido do modelo simples
      ..triggerText = triggerText;

    await isar.writeTxn(() async {
      await isar.habits.put(newHabit);
    });
  }

  Future<void> performHabit(Habit habit, bool isSuccess) async {
    bool success = false;
    if (habit.type == HabitType.Build) {
      if (isSuccess) {
        success = true;
      }
    } else {
      if (!isSuccess) {
        // Failure
      } else {
        success = true;
      }
    }

    // 1. Update Habit Logic (Inside Transaction)
    await isar.writeTxn(() async {
      // ... habit updates if any ...
      await isar.habits.put(habit);
    });

    // 2. Update Player Logic (Outside Transaction to prevent nesting)
    if (success) {
      await playerNotifier.addXP(habit.xpReward.toDouble());
    }
  }

  Future<void> editHabit(Habit habit) async {
    await isar.writeTxn(() async {
      await isar.habits.put(habit);
    });
  }

  Future<void> deleteHabit(Habit habit) async {
    await isar.writeTxn(() async {
      // 1. Apaga missões PENDENTES (não concluídas) vinculadas a este hábito
      // As concluídas (isCompleted = true) ficam para o histórico.
      await isar.missions
          .filter()
          .originHabit((q) => q.idEqualTo(habit.id))
          .and()
          .isCompletedEqualTo(false) // Deleta só o que falta fazer
          .deleteAll();

      // 2. Apaga o Hábito
      await isar.habits.delete(habit.id);
    });
  }
}

final habitControllerProvider =
    StateNotifierProvider<HabitNotifier, AsyncValue<void>>((ref) {
      final isar = ref.watch(isarProvider);
      final playerNotifier = ref.watch(playerControllerProvider.notifier);
      return HabitNotifier(isar, playerNotifier);
    });
