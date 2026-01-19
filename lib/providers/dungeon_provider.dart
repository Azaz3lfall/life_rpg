import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../models/models.dart';
import '../models/dungeon_model.dart';
import '../models/item_model.dart';
import 'isar_provider.dart';
import 'player_provider.dart';

// State for the Active Dungeon (if any)
final activeDungeonProvider = StateProvider<Dungeon?>((ref) => null);

// Dungeon Notifier
class DungeonNotifier extends StateNotifier<List<Dungeon>> {
  final Isar isar;
  final Ref ref;

  DungeonNotifier(this.isar, this.ref) : super([]) {
    _loadDungeons();
  }

  Future<void> _loadDungeons() async {
    final dungeons = await isar.dungeons.where().findAll();
    state = dungeons;

    // Check if any is active and set global state
    final active = dungeons.where((d) => d.isActive).firstOrNull;
    if (active != null) {
      ref.read(activeDungeonProvider.notifier).state = active;
    }
  }

  // Create a new Dungeon
  Future<void> createDungeon(
    String name,
    String description,
    List<Mission> missions,
  ) async {
    final dungeon = Dungeon()
      ..name = name
      ..description = description
      ..createdAt = DateTime.now()
      ..isActive = false
      ..isCompleted = false
      // Calculate Rewards based on missions
      ..xpReward = missions.fold(0, (sum, m) => sum + m.rank.baseXp)
      ..copperReward = missions.fold(0, (sum, m) => sum + m.rank.copperReward);

    await isar.writeTxn(() async {
      await isar.dungeons.put(dungeon);
      dungeon.missions.addAll(missions);
      await dungeon.missions.save();
    });

    await _loadDungeons();
  }

  // Enter Dungeon (Focus Mode)
  Future<void> enterDungeon(Dungeon dungeon) async {
    // 1. Deactivate others
    final currentActive = state.where((d) => d.isActive).firstOrNull;

    await isar.writeTxn(() async {
      if (currentActive != null) {
        currentActive.isActive = false;
        await isar.dungeons.put(currentActive);
      }

      dungeon.isActive = true;
      await isar.dungeons.put(dungeon);
    });

    ref.read(activeDungeonProvider.notifier).state = dungeon;
    await _loadDungeons();
  }

  // Complete a Mission inside Dungeon
  Future<void> checkDungeonCompletion(Dungeon dungeon) async {
    // Reload missions to be sure
    await dungeon.missions.load();

    final allDone = dungeon.missions.every((m) => m.isCompleted);

    if (allDone && !dungeon.isCompleted) {
      await _finishDungeon(dungeon);
    }
  }

  Future<void> _finishDungeon(Dungeon dungeon) async {
    final player = ref.read(playerStreamProvider).value;
    if (player == null) return;

    await isar.writeTxn(() async {
      dungeon.isCompleted = true;
      dungeon.isActive = false;
      dungeon.completedAt = DateTime.now();
      await isar.dungeons.put(dungeon);

      // Give Rewards
      // 1. Bonus XP (x2 multiplier for Dungeon clear)
      final bonusXP = dungeon.xpReward.toDouble();
      player.currentXP += bonusXP;

      // 2. Guaranteed Loot Item (Chest)
      final chest = Item()
        ..name = "Baú de Dungeon"
        ..icon = "🧰"
        ..description = "Recompensa por limpar ${dungeon.name}"
        ..rarity = ItemRarity.epic
        ..quantity = 1
        ..sellValue = 500; // 5 Pratas

      await isar.items.put(chest);
      player.inventory.add(chest);
      await player.inventory.save();
      await isar.players.put(player);
    });

    ref.read(activeDungeonProvider.notifier).state = null;
    await _loadDungeons();
  }

  // Abandon
  Future<void> abandonDungeon(Dungeon dungeon) async {
    await isar.writeTxn(() async {
      dungeon.isActive = false;
      await isar.dungeons.put(dungeon);
    });
    ref.read(activeDungeonProvider.notifier).state = null;
    await _loadDungeons();
  }
}

final dungeonNotifierProvider =
    StateNotifierProvider<DungeonNotifier, List<Dungeon>>((ref) {
      final isar = ref.watch(isarProvider);
      return DungeonNotifier(isar, ref);
    });
