import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:math';
import '../models/item_model.dart';
import 'package:isar/isar.dart';
import 'isar_provider.dart';
import '../models/models.dart';
import '../services/achievement_service.dart';

// Enum para tipos de atributos
enum AttributeType { strength, intellect, discipline }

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
  late final AchievementService achievementService;

  PlayerNotifier(this.isar) : super(const AsyncData(null)) {
    achievementService = AchievementService(isar);
  }

  // Initialize/Check player
  Future<void> initPlayer() async {
    final count = await isar.players.count();
    if (count == 0) {
      final newPlayer = Player()
        ..level = 1
        ..currentXP = 0
        ..totalCopper = 0
        ..name = "Hero";

      await isar.writeTxn(() async {
        await isar.players.put(newPlayer);
      });
      // Sanitização e Correção de Dados (Data Repair)
      final player = await isar.players.where().findFirst();
      if (player != null) {
        bool needsFix = false;

        // 1. DATA FIX: Negative Level or XP
        if (player.level < 1) {
          player.level = 1;
          needsFix = true;
        }
        if (player.currentXP < 0) {
          player.currentXP = 0;
          needsFix = true;
        }

        // 2. DATA FIX: Corrupted Money/Stats (Int64 Underflow or Logic Bug)
        // If money is vastly negative (like -9*10^18), it's a corruption.
        // Even small negatives shouldn't exist for copper/counters.

        if (player.totalCopper < 0) {
          player.totalCopper = 0;
          needsFix = true;
        }
        if (player.totalWealth < 0) {
          player.totalWealth = 0;
          needsFix = true;
        }

        // Fix Mission Counters
        if (player.countRankE < 0) {
          player.countRankE = 0;
          needsFix = true;
        }
        if (player.countRankD < 0) {
          player.countRankD = 0;
          needsFix = true;
        }
        if (player.countRankC < 0) {
          player.countRankC = 0;
          needsFix = true;
        }
        if (player.countRankB < 0) {
          player.countRankB = 0;
          needsFix = true;
        }
        if (player.countRankA < 0) {
          player.countRankA = 0;
          needsFix = true;
        }
        if (player.countRankS < 0) {
          player.countRankS = 0;
          needsFix = true;
        }
        if (player.countRankSS < 0) {
          player.countRankSS = 0;
          needsFix = true;
        }
        if (player.frogsEaten < 0) {
          player.frogsEaten = 0;
          needsFix = true;
        }

        if (needsFix) {
          await isar.writeTxn(() async {
            await isar.players.put(player);
          });
          print("🚨 DATA REPAIR: Player corruption fixed.");
        }
      }
    }
  }

  Future<void> completeMission(Mission mission) async {
    final player = await isar.players.where().findFirst();
    if (player == null) return;

    // Pre-load logic to avoid transaction issues
    await mission.originHabit.load();
    final originHabit = mission.originHabit.value;

    await isar.writeTxn(() async {
      // 0. CHECK IF ALREADY COMPLETED (Prevent double reward)
      // We re-fetch mission or check the passed object. Passed object might be stale?
      // Best to trust the object if it's from a live query, but let's be safe.
      // Actually completeMission passes the mission object.
      // If we want to be 100% safe against UI lag, we should re-fetch.
      // But for now, if mission.isCompleted is true, we stop.
      // 0. CHECK IF ALREADY COMPLETED
      // Permite desmarcar (Uncheck) se já estiver completa
      if (mission.isCompleted) {
        mission.isCompleted = false;
        // TODO: Decidir se removemos XP/Coins (Rollback).
        // Por enquanto, apenas reabre a missão. O usuário fica com o prêmio (Sitema de Honra/Exploit protection needed later).
        await isar.missions.put(mission);
        return;
      }

      // 1. PROGRESS LOGIC
      bool justCompleted = false;

      if (mission.targetCount > 1) {
        mission.currentCount++;
        if (mission.currentCount >= mission.targetCount) {
          mission.isCompleted = true;
          justCompleted = true;
        }
      } else {
        // Toggle behavior implies marking as true here
        mission.isCompleted = true;
        justCompleted = true;
      }

      await isar.missions.put(mission);

      // 2. REWARD LOGIC
      if (justCompleted) {
        // Check if there's an incomplete Daily Boss (debuff mechanic)
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final activeBoss = await isar.missions
            .filter()
            .dateEqualTo(today)
            .isDailyBossEqualTo(true)
            .isCompletedEqualTo(false)
            .findFirst();

        // Calculate Rewards based on Rank
        int copper = mission.rank.copperReward;
        int xp = 5; // Default fallback

        // Manual XP map (since we missed adding it to extension in models.dart)
        switch (mission.rank) {
          case MissionRank.E:
            xp = 5;
            break;
          case MissionRank.D:
            xp = 10;
            break;
          case MissionRank.C:
            xp = 25;
            break;
          case MissionRank.B:
            xp = 50;
            break;
          case MissionRank.A:
            xp = 100;
            break;
          case MissionRank.S:
            xp = 500;
            break;
          case MissionRank.SS:
            xp = 10000;
            break;
        }

        // Apply 50% XP debuff if there's an active boss and this mission is NOT the boss
        if (activeBoss != null && !mission.isDailyBoss) {
          xp = (xp * 0.5).round(); // 50% reduction
          print(
            "⚠️ DEBUFF: Boss '${activeBoss.title}' está ativo. XP reduzido em 50% para '${mission.title}'",
          );
        }

        // COMBO SYSTEM: Se completou missão menos de 10 minutos após a anterior
        double comboMultiplier = 1.0;
        if (player.lastMissionCompletedAt != null) {
          final timeSinceLastMission = now.difference(
            player.lastMissionCompletedAt!,
          );
          if (timeSinceLastMission.inMinutes < 10) {
            // Ativa combo baseado no número de combos consecutivos
            player.currentCombo++;
            if (player.currentCombo == 1) {
              comboMultiplier = 1.2; // x1.2 para primeiro combo
            } else if (player.currentCombo == 2) {
              comboMultiplier = 1.5; // x1.5 para segundo combo
            } else {
              comboMultiplier =
                  1.5 +
                  (player.currentCombo - 2) *
                      0.1; // +0.1 por combo adicional (max 2.0)
              if (comboMultiplier > 2.0) comboMultiplier = 2.0; // Cap em 2x
            }
            print(
              "🔥 COMBO x${comboMultiplier.toStringAsFixed(1)}! (${player.currentCombo} missões em sequência)",
            );
          } else {
            // Reset combo se passou mais de 10 minutos
            player.currentCombo = 0;
          }
        } else {
          // Primeira missão do dia, inicia combo
          player.currentCombo = 1;
        }

        // Atualiza timestamp da última missão
        player.lastMissionCompletedAt = now;

        // Aplica multiplicador de combo ao XP
        xp = (xp * comboMultiplier).round();

        if (mission.isDailyBoss) {
          copper *= 2;
          xp *= 2;
          player.frogsEaten++;
        }

        // Apply Rewards
        player.totalCopper += copper;
        player.totalWealth += copper;
        player.currentXP += xp;
        player.totalMissionsCompleted++;
        player.currentStreak++;

        // Update Rank Counters
        switch (mission.rank) {
          case MissionRank.E:
            player.countRankE++;
            break;
          case MissionRank.D:
            player.countRankD++;
            break;
          case MissionRank.C:
            player.countRankC++;
            break;
          case MissionRank.B:
            player.countRankB++;
            break;
          case MissionRank.A:
            player.countRankA++;
            break;
          case MissionRank.S:
            player.countRankS++;
            break;
          case MissionRank.SS:
            player.countRankSS++;
            break;
        }

        // 3. LOOT DROP SYSTEM (RNG)
        await _rollForLoot(player, mission.rank, isar);

        // ATTRIBUTE SYSTEM: Atualiza atributos baseado no tipo de missão
        final attributeXP = (xp * 0.1).round(); // 10% do XP vai para atributos
        final missionType = _detectMissionType(mission, originHabit);

        switch (missionType) {
          case AttributeType.strength:
            player.strength += attributeXP;
            break;
          case AttributeType.intellect:
            player.intellect += attributeXP;
            break;
          case AttributeType.discipline:
            player.discipline += attributeXP;
            break;
        }

        // Level UP Logic
        while (player.currentXP >= player.xpToNextLevel) {
          player.currentXP -= player.xpToNextLevel;
          player.level++;
          // Milestone Bonus
          if (player.level % 5 == 0) {
            player.totalCopper += player.level * 10;
          }
        }
      }

      await isar.players.put(player);

      // 4. HABIT STREAK UPDATE (Fix)
      // Use pre-loaded habit to avoid IsarLink loadSync inside transaction
      if (originHabit != null) {
        originHabit.currentStreak++;
        await isar.habits.put(originHabit);
      }
    });

    // 3. CHECK ACHIEVEMENTS
    final freshPlayer = await isar.players.where().findFirst();
    if (freshPlayer != null) {
      await achievementService.checkAchievements(freshPlayer);
    }
  }

  Future<void> addXP(double amount) async {
    final player = await isar.players.where().findFirst();
    if (player != null) {
      await isar.writeTxn(() async {
        player.currentXP += amount;
        while (player.currentXP >= player.xpToNextLevel) {
          player.currentXP -= player.xpToNextLevel;
          player.level++;
        }
        await isar.players.put(player);
      });
    }
  }

  Future<void> addCoins(int amount) async {
    final player = await isar.players.where().findFirst();
    if (player != null) {
      await isar.writeTxn(() async {
        player.totalCopper += amount;
        await isar.players.put(player);
      });
    }
  }

  // --- DOPPELGÄNGER LOGIC ---
  Future<void> addShadowXP(double amount) async {
    final player = await isar.players.where().findFirst();
    if (player != null) {
      await isar.writeTxn(() async {
        player.shadowXP += amount;

        // Shadow Max XP Formula: Level * 100 (Same as player for symmetry)
        double shadowMaxXP = player.shadowLevel * 100.0;

        while (player.shadowXP >= shadowMaxXP) {
          player.shadowXP -= shadowMaxXP;
          player.shadowLevel++;
          shadowMaxXP = player.shadowLevel * 100.0; // Recalculate for next loop
          print("👻 DOPPELGÄNGER LEVEL UP! Now Level ${player.shadowLevel}");
        }
        await isar.players.put(player);
      });
    }
  }

  Future<void> reduceShadowXP(double amount) async {
    final player = await isar.players.where().findFirst();
    if (player != null) {
      await isar.writeTxn(() async {
        player.shadowXP -= amount;
        if (player.shadowXP < 0) player.shadowXP = 0;
        await isar.players.put(player);
      });
    }
  }

  // Detecta o tipo de atributo baseado no título da missão ou hábito
  AttributeType _detectMissionType(Mission mission, Habit? originHabit) {
    final title = mission.title.toLowerCase();
    final habitTitle = originHabit?.title.toLowerCase() ?? '';

    // Keywords para cada tipo
    final strengthKeywords = [
      'academia',
      'treino',
      'exercício',
      'corrida',
      'caminhada',
      'musculação',
      'força',
      'saúde',
      'físico',
      'esporte',
      'yoga',
      'alongamento',
      'beber água',
      'água',
      'dormir',
      'sono',
      'alimentação',
      'comida',
    ];

    final intellectKeywords = [
      'estudar',
      'estudo',
      'ler',
      'leitura',
      'código',
      'programar',
      'flutter',
      'dart',
      'aprender',
      'curso',
      'tutorial',
      'livro',
      'pesquisa',
      'análise',
      'desenvolver',
      'criar app',
      'projeto',
      'técnico',
    ];

    final disciplineKeywords = [
      'trabalho',
      'financeiro',
      'dinheiro',
      'investir',
      'economizar',
      'poupar',
      'orçamento',
      'conta',
      'boleto',
      'salário',
      'renda',
      'gasto',
      'despesa',
      'organizar',
      'planejar',
      'meta',
      'objetivo',
      'responsabilidade',
    ];

    // Verifica no título da missão
    for (final keyword in strengthKeywords) {
      if (title.contains(keyword) || habitTitle.contains(keyword)) {
        return AttributeType.strength;
      }
    }

    for (final keyword in intellectKeywords) {
      if (title.contains(keyword) || habitTitle.contains(keyword)) {
        return AttributeType.intellect;
      }
    }

    for (final keyword in disciplineKeywords) {
      if (title.contains(keyword) || habitTitle.contains(keyword)) {
        return AttributeType.discipline;
      }
    }

    // Default: distribui igualmente ou usa discipline como padrão
    return AttributeType.discipline;
  }

  Future<void> setAvatar(String avatarPath) async {
    final player = await isar.players.where().findFirst();
    if (player != null) {
      await isar.writeTxn(() async {
        player.avatarPath = avatarPath;
        await isar.players.put(player);
      });
    }
  }

  Future<void> updateProfile({
    String? name,
    String? avatarPath,
    String? avatarColor,
    String? backgroundPath,
  }) async {
    final player = await isar.players.where().findFirst();
    if (player != null) {
      await isar.writeTxn(() async {
        if (name != null && name.isNotEmpty) player.name = name;
        if (avatarPath != null) player.avatarPath = avatarPath;
        if (avatarColor != null) player.avatarColor = avatarColor;
        if (backgroundPath != null) player.backgroundPath = backgroundPath;

        await isar.players.put(player);
      });
    }
  }

  // --- LOOT SYSTEM ---
  Future<void> _rollForLoot(Player player, MissionRank rank, Isar isar) async {
    final rng = Random();

    // Chance de Drop baseada no Rank
    // E: 10%, D: 15%, C: 20%, B: 25%, A: 30%, S: 50%, SS: 100%
    double dropChance = 0.10;
    switch (rank) {
      case MissionRank.E:
        dropChance = 0.10;
        break;
      case MissionRank.D:
        dropChance = 0.15;
        break;
      case MissionRank.C:
        dropChance = 0.20;
        break;
      case MissionRank.B:
        dropChance = 0.25;
        break;
      case MissionRank.A:
        dropChance = 0.30;
        break;
      case MissionRank.S:
        dropChance = 0.50;
        break;
      case MissionRank.SS:
        dropChance = 1.00;
        break;
    }

    if (rng.nextDouble() <= dropChance) {
      // Dropou!
      final newItem = _generateRandomItem(rank);
      await isar.items.put(newItem);

      player.inventory.add(newItem);
      await player.inventory.save();

      print("🎁 DROP: ${newItem.name} (${newItem.rarity.name})!");
    }
  }

  Item _generateRandomItem(MissionRank rank) {
    final rng = Random();
    final item = Item();

    // Determina raridade baseada no Rank da Missão
    // Lógica simplificada
    if (rank.index >= MissionRank.S.index) {
      item.rarity =
          ItemRarity.values[3 + rng.nextInt(3)]; // Epic, Legendary, Mythic
    } else if (rank.index >= MissionRank.B.index) {
      item.rarity = ItemRarity.values[2 + rng.nextInt(2)]; // Rare, Epic
    } else {
      item.rarity = ItemRarity.values[rng.nextInt(3)]; // Common, Uncommon, Rare
    }

    // Nomes Aleatórios (Placeholder)
    final lootTable = [
      (name: "Poção de XP", icon: "🧪", desc: "Aumenta XP ganho."),
      (name: "Token de Slime", icon: "🟢", desc: "Gosma de monstro fraco."),
      (name: "Fragmento de Cristal", icon: "💎", desc: "Brilha no escuro."),
      (name: "Pergaminho Antigo", icon: "📜", desc: "Contém sabedoria."),
      (name: "Biscoito da Sorte", icon: "🥠", desc: "Uma mensagem do destino."),
      (
        name: "Moeda Antiga",
        icon: "🪙",
        desc: "Vale muito para colecionadores.",
      ),
      (name: "Chave Enferrujada", icon: "🗝️", desc: "Abre algo velho."),
      (name: "Ticket Dourado", icon: "🎫", desc: "Acesso VIP."),
    ];

    final loot = lootTable[rng.nextInt(lootTable.length)];

    item.name = loot.name;
    item.icon = loot.icon;
    item.description = loot.desc;
    item.quantity = 1;
    item.sellValue = (item.rarity.index + 1) * 50; // Valor base

    return item;
  }
}

final playerControllerProvider =
    StateNotifierProvider<PlayerNotifier, AsyncValue<void>>((ref) {
      final isar = ref.watch(isarProvider);
      return PlayerNotifier(isar);
    });
