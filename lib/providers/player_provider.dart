import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'isar_provider.dart';
import '../models/models.dart';

// Provides the current player from the database
final playerStreamProvider = StreamProvider<Player?>((ref) async* {
  final isar = ref.watch(isarProvider);
  // Watch the first player found (should be only one)
  yield* isar.players.where().watch(fireImmediately: true).map((events) {
    if (events.isEmpty) return null;
    return events.first;
  });
});

class PlayerNotifier extends StateNotifier<AsyncValue<void>> {
  final Isar isar;

  PlayerNotifier(this.isar) : super(const AsyncData(null));

  // Initialize/Check player
  Future<void> initPlayer() async {
    final count = await isar.players.count();
    if (count == 0) {
      final newPlayer = Player()
        ..currentLevel = 1
        ..currentXP = 0
        ..coins = 0
        ..currentHP = 100.0
        ..maxHP = 100.0;

      await isar.writeTxn(() async {
        await isar.players.put(newPlayer);
      });
    } else {
      // MIGRATION: Fix existing players with 0 HP or NaN Wealth
      final player = await isar.players.where().findFirst();
      if (player != null) {
        bool needsUpdate = false;

        if (player.maxHP <= 0.1 || player.maxHP.isNaN) {
          player.maxHP = 100.0;
          player.currentHP = 100.0;
          needsUpdate = true;
        }

        // Fix NaN Wealth
        if (player.totalWealth.isNaN) {
          player.totalWealth = 0.0;
          needsUpdate = true;
        }

        if (needsUpdate) {
          await isar.writeTxn(() async {
            await isar.players.put(player);
          });
        }
      }
    }

    // Always ensure habits are seeded
    await seedVitalityHabits(isar);
  }

  Future<void> addXP(double amount) async {
    final player = await isar.players.where().findFirst();
    if (player != null) {
      await isar.writeTxn(() async {
        player.currentXP += amount;
        // Check level up logic here later
        // if (player.currentXP >= player.xpToNextLevel) ...
        await isar.players.put(player);
      });
    }
  }

  Future<void> removeXP(double amount) async {
    final player = await isar.players.where().findFirst();
    if (player != null) {
      await isar.writeTxn(() async {
        player.currentXP = (player.currentXP - amount).clamp(
          0.0,
          double.infinity,
        );
        await isar.players.put(player);
      });
    }
  }

  Future<void> addCoins(int amount) async {
    final player = await isar.players.where().findFirst();
    if (player != null) {
      await isar.writeTxn(() async {
        player.coins += amount;
        await isar.players.put(player);
      });
    }
  }

  // Função para popular o banco se estiver vazio ou com falta de vitais
  Future<void> seedVitalityHabits(Isar isar) async {
    final vitalHabits = [
      // 1. O Básico da Sobrevivência
      Habit()
        ..title = "💧 Beber 2L de Água"
        ..xpReward = 15
        ..xpPenalty = 30
        ..isPositive = true,

      // 2. O Sono Reparador
      Habit()
        ..title = "💤 Dormir antes das 23h"
        ..xpReward = 50
        ..xpPenalty = 100
        ..isPositive = true,

      // 3. O Buff de Movimento
      Habit()
        ..title = "🚶 Caminhada/Alongamento (15min)"
        ..xpReward = 20
        ..xpPenalty = 40
        ..isPositive = true,

      // 4. O Veneno
      Habit()
        ..title = "🍔 Fast Food / Açúcar Exagerado"
        ..xpReward = 0
        ..xpPenalty = 60
        ..isPositive = false,
    ];

    await isar.writeTxn(() async {
      // Obter todos os hábitos existentes para verificar por título
      final existingHabits = await isar.habits.where().findAll();

      for (final vital in vitalHabits) {
        // Verifica se já existe um hábito com o mesmo título
        final exists = existingHabits.any((h) => h.title == vital.title);
        if (!exists) {
          await isar.habits.put(vital);
        }
      }
    });
  }
}

final playerControllerProvider =
    StateNotifierProvider<PlayerNotifier, AsyncValue<void>>((ref) {
      final isar = ref.watch(isarProvider);
      return PlayerNotifier(isar);
    });
