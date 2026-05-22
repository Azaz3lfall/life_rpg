import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:showcaseview/showcaseview.dart';
import 'grimoire_screen.dart';
import 'package:isar/isar.dart';
import '../models/models.dart';
import '../providers/isar_provider.dart';
import '../providers/player_provider.dart'; // Para acessar playerStreamProvider
import '../services/game_master_service.dart';

final rewardsProvider = FutureProvider<List<Reward>>((ref) async {
  final isar = ref.watch(isarProvider);
  final rewards = await isar.rewards.where().findAll();

  // Seed 'Runa de Ícelos' if missing
  final hasRune = rewards.any((r) => r.title == "Runa de Ícelos");
  if (!hasRune) {
    final rune = Reward()
      ..title = "Runa de Ícelos"
      ..cost =
          500 // 5 Pratas (50 Cobre = 1 Prata, então 500 Cobre = 5 Pratas)
      ..icon = "💤"
      ..isOneTime = false
      ..isLootBox = false; // Item comprável normal na loja

    await isar.writeTxn(() async {
      await isar.rewards.put(rune);
    });
    return await isar.rewards.where().findAll();
  }

  return rewards;
});

class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key});

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> {
  final GlobalKey _keyLootBox = GlobalKey();
  final GlobalKey _keyWallet = GlobalKey();

  bool _tutorialChecked = false;

  void _checkTutorial(BuildContext context) async {
    final isar = ref.read(isarProvider);
    final settings = await isar.appSettings.where().findFirst();
    if (settings != null && !settings.tutorialShopSeen && context.mounted) {
      ShowCaseWidget.of(context).startShowCase([_keyWallet, _keyLootBox]);
    }
  }

  void _completeTutorial() async {
    final isar = ref.read(isarProvider);
    var settings = await isar.appSettings.where().findFirst();
    if (settings != null) {
      settings.tutorialShopSeen = true;
      await isar.writeTxn(() async {
        await isar.appSettings.put(settings);
      });
    }

    if (mounted) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("🎓 Capítulo 3 Completo!"),
          content: const Text(
            "O Mercado é onde seus esforços viram tesouros.\n\nAventure-se e gaste com sabedoria.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Depois"),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const GrimoireScreen()),
                );
              },
              child: const Text("Ir para Grimório"),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rewardsAsync = ref.watch(rewardsProvider);
    final playerStream = ref.watch(playerStreamProvider);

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
          backgroundColor: const Color(0xFF121212),
          appBar: AppBar(
            title: const Text("Mercador de Itens"),
            backgroundColor: Colors.transparent,
            actions: [
              // Loot Box Button
              Showcase(
                key: _keyLootBox,
                title: 'Caixa de Pandora (Loot Box)',
                description:
                    'Tente a sorte para ganhar itens raros.\nCusta 100 Moedas.',
                child: IconButton(
                  icon: const Icon(
                    Icons.inventory_2,
                    color: Colors.purpleAccent,
                  ),
                  tooltip: "Loot Box",
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => const LootBoxDialog(),
                  ),
                ),
              ),
              // Mostra saldo atual no topo (formato Ouro/Prata/Cobre)
              playerStream.when(
                data: (p) {
                  if (p == null) return const SizedBox();
                  final totalCopper = p.totalCopper;
                  final gold = totalCopper ~/ 10000;
                  final silver = (totalCopper % 10000) ~/ 100;
                  final copper = totalCopper % 100;

                  return Padding(
                    padding: const EdgeInsets.only(right: 20),
                    child: Center(
                      child: Showcase(
                        key: _keyWallet,
                        title: 'Seu Tesouro',
                        description:
                            '100 Cobre = 1 Prata.\n100 Prata = 1 Ouro.\nFique rico na vida real para ficar rico aqui.',
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (gold > 0) ...[
                              Text(
                                "$gold",
                                style: const TextStyle(
                                  color: Colors.amber,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Icon(
                                Icons.circle,
                                color: Colors.amber,
                                size: 12,
                              ),
                              const SizedBox(width: 4),
                            ],
                            if (silver > 0 || gold > 0) ...[
                              Text(
                                "$silver",
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Icon(
                                Icons.circle,
                                color: Colors.grey,
                                size: 12,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              "$copper",
                              style: const TextStyle(
                                color: Colors.brown,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Icon(
                              Icons.circle,
                              color: Colors.brown,
                              size: 12,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                loading: () => const SizedBox(),
                error: (_, __) => const SizedBox(),
              ),
            ],
          ),
          body: rewardsAsync.when(
            data: (rewards) {
              return _buildShopBody(rewards, ref, context);
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, s) => Center(child: Text("Erro: $e")),
          ),
          floatingActionButton: FloatingActionButton.extended(
            icon: const Icon(Icons.auto_awesome),
            label: const Text("Encomendar (IA)"),
            backgroundColor: Colors.purpleAccent,
            onPressed: () => _showOracleShopDialog(context, ref),
          ),
        );
      },
    );
  }

  Widget _buildShopBody(
    List<Reward> rewards,
    WidgetRef ref,
    BuildContext context,
  ) {
    if (rewards.isEmpty) {
      return _buildEmptyShop(context, ref);
    }
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.8,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: rewards.length,
      itemBuilder: (context, index) {
        return _buildRewardCard(context, ref, rewards[index]);
      },
    );
  }

  Widget _buildRewardCard(BuildContext context, WidgetRef ref, Reward reward) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.amber.withOpacity(0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(reward.icon ?? "🎁", style: const TextStyle(fontSize: 40)),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Text(
              reward.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),

          const SizedBox(height: 10),
          GestureDetector(
            onLongPress: () => _editItem(context, ref, reward),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
              onPressed: () => _purchaseItem(context, ref, reward),
              child: Text(
                "${reward.cost} Coins",
                style: const TextStyle(color: Colors.black),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _editItem(BuildContext context, WidgetRef ref, Reward reward) {
    final costCtrl = TextEditingController(text: reward.cost.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Editar ${reward.title}"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Novo Custo (Cobre):"),
            TextField(controller: costCtrl, keyboardType: TextInputType.number),
            const SizedBox(height: 10),
            _buildConversionPreview(costCtrl),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            onPressed: () async {
              final newCost = int.tryParse(costCtrl.text) ?? reward.cost;
              final isar = ref.read(isarProvider);
              await isar.writeTxn(() async {
                reward.cost = newCost;
                await isar.rewards.put(reward);
              });
              ref.invalidate(rewardsProvider);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text("Salvar"),
          ),
        ],
      ),
    );
  }

  Widget _buildConversionPreview(TextEditingController ctrl) {
    return ValueListenableBuilder(
      valueListenable: ctrl,
      builder: (context, val, _) {
        final amt = int.tryParse(val.text) ?? 0;
        final gold = amt ~/ 10000;
        final silver = (amt % 10000) ~/ 100;
        final copper = amt % 100;
        return Text(
          "$gold Ouro, $silver Prata, $copper Cobre",
          style: const TextStyle(color: Colors.grey, fontSize: 12),
        );
      },
    );
  }

  void _purchaseItem(BuildContext context, WidgetRef ref, Reward reward) async {
    final isar = ref.read(isarProvider);
    final player = await isar.players.where().findFirst();

    if (player == null) return;

    if (player.totalCopper >= reward.cost) {
      // Compra com sucesso
      await isar.writeTxn(() async {
        player.totalCopper -= reward.cost;
        await isar.players.put(player);

        if (reward.title == "Runa de Ícelos") {
          player.icelosRunes++;
        }

        if (reward.isOneTime) {
          await isar.rewards.delete(
            reward.id,
          ); // Remove da loja se for item único
        }
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Você comprou: ${reward.title}! Aproveite."),
            backgroundColor: Colors.green,
          ),
        );
        // Atualiza a lista
        ref.invalidate(rewardsProvider);
      }
    } else {
      // Sem dinheiro
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Ouro insuficiente! Vá completar missões."),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildEmptyShop(BuildContext context, WidgetRef ref) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.store_mall_directory, size: 80, color: Colors.grey),
          const SizedBox(height: 10),
          const Text(
            "A loja está vazia.",
            style: TextStyle(color: Colors.grey),
          ),
          TextButton(
            onPressed: () => _showAddRewardDialog(context, ref),
            child: const Text("Criar Recompensas"),
          ),
        ],
      ),
    );
  }

  void _showAddRewardDialog(BuildContext context, WidgetRef ref) {
    final titleCtrl = TextEditingController();
    final costCtrl = TextEditingController(text: "50");
    bool isOneTime = false;
    bool isLootBox = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text("Criar Item na Loja"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // BUTTON TO ASK ORACLE
                OutlinedButton.icon(
                  icon: const Icon(
                    Icons.auto_awesome,
                    color: Colors.purpleAccent,
                  ),
                  label: const Text("Encomendar ao Oráculo (Gerar Itens)"),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    _showOracleShopDialog(context, ref);
                  },
                ),
                const SizedBox(height: 10),
                const Divider(),
                const SizedBox(height: 10),

                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: "Nome (Ex: Pizza)",
                  ),
                ),
                TextField(
                  controller: costCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "Custo"),
                ),
                SwitchListTile(
                  title: const Text("Item Único?"),
                  subtitle: const Text("Some após comprar"),
                  value: isOneTime,
                  onChanged: (val) => setState(() => isOneTime = val),
                  activeColor: Colors.amber,
                ),
                SwitchListTile(
                  title: const Text("Item de Loot Box?"),
                  subtitle: const Text("Pode ser ganho no sorteio"),
                  value: isLootBox,
                  onChanged: (val) => setState(() => isLootBox = val),
                  activeColor: Colors.purpleAccent,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Cancelar"),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (titleCtrl.text.isNotEmpty) {
                    final isar = ref.read(isarProvider);
                    final newItem = Reward()
                      ..title = titleCtrl.text
                      ..cost = int.parse(
                        costCtrl.text.isEmpty ? "0" : costCtrl.text,
                      )
                      ..icon = "🎒"
                      ..isOneTime = isOneTime
                      ..isLootBox = isLootBox;

                    await isar.writeTxn(
                      () async => await isar.rewards.put(newItem),
                    );
                    ref.invalidate(rewardsProvider); // Atualiza UI
                    if (ctx.mounted) Navigator.pop(ctx);
                  }
                },
                child: const Text("Criar"),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showOracleShopDialog(BuildContext context, WidgetRef ref) {
    final themeCtrl = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text("Encomendar Estoque 📦"),
          content: isLoading
              ? const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 10),
                    Text("O Oráculo está forjando itens..."),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("Diga um tema para os novos itens:"),
                    TextField(
                      controller: themeCtrl,
                      decoration: const InputDecoration(
                        hintText: "Ex: Armas Lendárias, Comidas, Gadgets...",
                      ),
                    ),
                  ],
                ),
          actions: !isLoading
              ? [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text("Cancelar"),
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text("Encomendar"),
                    onPressed: () async {
                      if (themeCtrl.text.isEmpty) return;

                      setState(() => isLoading = true);
                      try {
                        final isar = ref.read(isarProvider);
                        final gm = GameMasterService(isar);
                        final items = await gm.generateShopItems(
                          themeCtrl.text,
                        );

                        if (items.isNotEmpty) {
                          await isar.writeTxn(() async {
                            for (var item in items) {
                              final reward = Reward()
                                ..title = item['title']
                                ..cost = item['cost'] is int
                                    ? item['cost']
                                    : 100
                                ..icon = item['icon'] ?? "📦"
                                ..isLootBox = false
                                ..isOneTime = false;
                              await isar.rewards.put(reward);
                            }
                          });
                          ref.invalidate(rewardsProvider);
                          if (context.mounted) Navigator.pop(ctx);
                        }
                      } catch (e) {
                        // erro
                      } finally {
                        if (context.mounted) {
                          setState(() => isLoading = false);
                        }
                      }
                    },
                  ),
                ]
              : [],
        ),
      ),
    );
  }
}

class LootBoxDialog extends ConsumerStatefulWidget {
  const LootBoxDialog({super.key});

  @override
  ConsumerState<LootBoxDialog> createState() => _LootBoxDialogState();
}

class _LootBoxDialogState extends ConsumerState<LootBoxDialog> {
  Reward? _wonReward;
  bool _isRolling = false;

  void _openBox() async {
    setState(() => _isRolling = true);

    // Simulate roll
    await Future.delayed(const Duration(seconds: 2));

    final isar = ref.read(isarProvider);
    final lootOptions = await isar.rewards
        .filter()
        .isLootBoxEqualTo(true)
        .findAll();

    if (lootOptions.isNotEmpty) {
      // Pick random
      final random = DateTime.now().millisecondsSinceEpoch % lootOptions.length;
      final won = lootOptions[random];

      setState(() {
        _wonReward = won;
        _isRolling = false;
      });
    } else {
      setState(() => _isRolling = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Nenhum item de Loot Box configurado!")),
        );
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1E1E1E),
      title: const Text(
        "Loot Box",
        style: TextStyle(color: Colors.purpleAccent),
        textAlign: TextAlign.center,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_isRolling)
            const Column(
              children: [
                CircularProgressIndicator(color: Colors.purpleAccent),
                SizedBox(height: 16),
                Text(
                  "Sorteando recompensa...",
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            )
          else if (_wonReward != null)
            Column(
              children: [
                const Icon(Icons.emoji_events, size: 60, color: Colors.amber),
                const SizedBox(height: 16),
                Text("Você ganhou:", style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 8),
                Text(
                  _wonReward!.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _wonReward!.icon ?? "🎁",
                  style: const TextStyle(fontSize: 40),
                ),
              ],
            )
          else
            Column(
              children: [
                const Icon(
                  Icons.inventory_2,
                  size: 60,
                  color: Colors.purpleAccent,
                ),
                const SizedBox(height: 16),
                const Text(
                  "Tentar a sorte?",
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 8),
                const Text(
                  "Custo: Gratí (Por enquanto)",
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
        ],
      ),
      actions: [
        if (!_isRolling && _wonReward == null)
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar"),
          ),

        if (!_isRolling && _wonReward == null)
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purpleAccent,
            ),
            onPressed: _openBox,
            child: const Text("ABRIR", style: TextStyle(color: Colors.white)),
          ),

        if (_wonReward != null)
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Retirar"),
          ),
      ],
    );
  }
}
