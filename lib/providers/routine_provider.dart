import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../models/models.dart';
import 'isar_provider.dart';

final routinesStreamProvider = StreamProvider<List<Routine>>((ref) async* {
  final isar = ref.watch(isarProvider);
  yield* isar.routines.where().watch(fireImmediately: true);
});

class RoutineController extends StateNotifier<AsyncValue<void>> {
  final Isar isar;

  RoutineController(this.isar) : super(const AsyncData(null));

  Future<void> createRoutine({
    required String title,
    required String timeOfDay,
    required List<bool> weekDays,
    Habit? linkedHabit,
    Goal? linkedGoal,
  }) async {
    state = const AsyncLoading();
    try {
      final routine = Routine()
        ..title = title
        ..timeOfDay = timeOfDay
        ..weekDays = weekDays;

      if (linkedHabit != null) routine.originHabit.value = linkedHabit;
      if (linkedGoal != null) routine.originGoal.value = linkedGoal;

      await isar.writeTxn(() async {
        await isar.routines.put(routine);
        if (linkedHabit != null) await routine.originHabit.save();
        if (linkedGoal != null) await routine.originGoal.save();
      });
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> deleteRoutine(Id id) async {
    state = const AsyncLoading();
    try {
      await isar.writeTxn(() async {
        await isar.routines.delete(id);
      });
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

final routineControllerProvider =
    StateNotifierProvider<RoutineController, AsyncValue<void>>((ref) {
      final isar = ref.watch(isarProvider);
      return RoutineController(isar);
    });
