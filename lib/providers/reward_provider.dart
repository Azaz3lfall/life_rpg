import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'isar_provider.dart';
import '../models/models.dart';
import 'player_provider.dart';

class RewardNotifier extends StateNotifier<AsyncValue<List<Reward>>> {
  final Isar isar;
  final PlayerNotifier playerNotifier;

  RewardNotifier(this.isar, this.playerNotifier) : super(const AsyncLoading()) {
    loadRewards();
  }

  Future<void> loadRewards() async {
    try {
      final rewards = await isar.rewards.where().findAll();
      state = AsyncData(rewards);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> addReward(String title, int cost) async {
    final newReward = Reward()
      ..title = title
      ..cost = cost;

    await isar.writeTxn(() async {
      await isar.rewards.put(newReward);
    });
    loadRewards();
  }

  Future<void> deleteReward(Reward reward) async {
    await isar.writeTxn(() async {
      await isar.rewards.delete(reward.id);
    });
    loadRewards();
  }

  Future<String> purchaseReward(Reward reward) async {
    try {
      final player = await isar.players.where().findFirst();
      if (player == null) {
        return 'Erro: Jogador não encontrado.';
      }

      if (player.coins < reward.cost) {
        return 'Saldo insuficiente. Você precisa de ${reward.cost} coins.';
      }

      await isar.writeTxn(() async {
        // Deduct coins
        player.coins -= reward.cost;
        await isar.players.put(player);

        // Handle one-time rewards
        if (reward.isOneTime) {
          await isar.rewards.delete(reward.id);
        }
      });

      // Refresh rewards list if we deleted something
      if (reward.isOneTime) {
        loadRewards();
      }

      return 'Compra realizada: "${reward.title}"!';
    } catch (e) {
      return 'Erro ao processar compra: $e';
    }
  }
}

final rewardControllerProvider =
    StateNotifierProvider<RewardNotifier, AsyncValue<List<Reward>>>((ref) {
      final isar = ref.watch(isarProvider);
      final playerNotifier = ref.watch(playerControllerProvider.notifier);
      return RewardNotifier(isar, playerNotifier);
    });
