import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'isar_provider.dart';
import '../models/models.dart';

// --- TRANSACTION CONTROLLER ---
class TransactionNotifier
    extends StateNotifier<AsyncValue<List<GemTransaction>>> {
  final Isar isar;

  TransactionNotifier(this.isar) : super(const AsyncLoading()) {
    _loadRecentTransactions();
  }

  Future<void> _loadRecentTransactions() async {
    try {
      // Load last 50 transactions
      final txs = await isar.gemTransactions
          .where()
          .sortByDateDesc()
          .limit(50)
          .findAll();
      state = AsyncData(txs);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> addTransaction({
    required String title,
    required double amount,
    required TransactionType type,
  }) async {
    final newTx = GemTransaction()
      ..title = title
      ..amount = amount
      ..type = type
      ..date = DateTime.now();

    await isar.writeTxn(() async {
      // 1. Save Transaction
      await isar.gemTransactions.put(newTx);

      // 2. Update Player Wealth
      final player = await isar.players.where().findFirst();
      if (player != null) {
        // Safe update: handle NaN
        double currentWealth = player.totalWealth.isNaN
            ? 0.0
            : player.totalWealth;
        player.totalWealth = currentWealth + amount;
        await isar.players.put(player);
      }
    });

    // Reload list
    _loadRecentTransactions();
  }
}

final transactionProvider =
    StateNotifierProvider<
      TransactionNotifier,
      AsyncValue<List<GemTransaction>>
    >((ref) {
      final isar = ref.watch(isarProvider);
      return TransactionNotifier(isar);
    });

// --- GOAL CONTROLLER ---
class GoalNotifier extends StateNotifier<AsyncValue<List<Goal>>> {
  final Isar isar;

  GoalNotifier(this.isar) : super(const AsyncLoading()) {
    _loadGoals();
  }

  Future<void> _loadGoals() async {
    try {
      final goals = await isar.goals.where().findAll();
      state = AsyncData(goals);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> addGoal(
    String title,
    double target,
    String unit, {
    String? desc,
  }) async {
    final newGoal = Goal()
      ..title = title
      ..targetValue = target
      ..unit = unit
      ..description = desc
      ..currentValue = 0.0
      ..isCompleted = false;

    await isar.writeTxn(() async {
      await isar.goals.put(newGoal);
    });
    _loadGoals();
  }

  Future<void> updateProgress(Goal goal, double newValue) async {
    await isar.writeTxn(() async {
      goal.currentValue = newValue;
      if (goal.currentValue >= goal.targetValue) {
        goal.isCompleted = true;
      } else {
        goal.isCompleted = false;
      }
      await isar.goals.put(goal);
    });
    _loadGoals();
  }

  Future<void> deleteGoal(Goal goal) async {
    await isar.writeTxn(() async {
      await isar.goals.delete(goal.id);
    });
    _loadGoals();
  }
}

final goalProvider =
    StateNotifierProvider<GoalNotifier, AsyncValue<List<Goal>>>((ref) {
      final isar = ref.watch(isarProvider);
      return GoalNotifier(isar);
    });
