import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:intl/intl.dart';
import 'package:showcaseview/showcaseview.dart';

import '../providers/isar_provider.dart';
import '../models/models.dart';
import '../providers/player_provider.dart';
import 'habit_creation_screen.dart';
import 'grimoire_screen.dart';
import 'crystal_ball_screen.dart';
// import 'avatar_selection_dialog.dart';

import '../services/habit_service.dart';
import 'shop_screen.dart';
import 'inventory_screen.dart';
import '../providers/financial_provider.dart';
import 'about_screen.dart';

import 'dungeon_creation_screen.dart';
import 'active_dungeon_screen.dart';

import '../widgets/add_mission_dialog.dart';
import 'profile_screen.dart'; // Import ProfileScreen

// ==========================================
// 📡 PROVIDERS (As Antenas do App)
// ==========================================

// 1. Ouve o Player (Sempre atualizado) - Reutilizar do player_provider
// playerStreamProvider já está lá

// 2. Ouve as Missões de HOJE
final todaysMissionsProvider = StreamProvider<List<Mission>>((ref) async* {
  final isar = ref.watch(isarProvider);
  final today = DateUtils.dateOnly(DateTime.now());

  // Query Complexa:
  // 1. Missões de HOJE (Habit ou Avulsa)
  // OU
  // 2. Missões Avulsas (Sem Hábito) que estão atrasadas mas não venceram (expiryDate)
  yield* isar.missions
      .filter()
      .group((q) => q.dateEqualTo(today).and().isCompletedEqualTo(false))
      .or()
      .group(
        (q) => q
            .originHabitIsNull() // É quest avulsa (One-off)
            .and()
            .isCompletedEqualTo(false) // Não completou
            .and()
            .group(
              (q2) => q2
                  .expiryDateIsNull() // Sem validade (Eterna até completar)
                  .or()
                  .expiryDateGreaterThan(today), // Validade ainda ok
            ),
      )
      .sortByIsCompleted()
      .thenByRankDesc()
      .watch(fireImmediately: true);
});

// 📱 TELA PRINCIPAL (DASHBOARD)
// ==========================================

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  // CHAVES PARA O TUTORIAL
  final GlobalKey _oneAvatarKey = GlobalKey();
  final GlobalKey _twoXpKey = GlobalKey();
  final GlobalKey _fourFabKey = GlobalKey();
  final GlobalKey _keyGrimoire = GlobalKey();
  final GlobalKey _keyInventory = GlobalKey();
  final GlobalKey _keyShop = GlobalKey();
  final GlobalKey _keyCrystal = GlobalKey();
  final GlobalKey _keyInfo = GlobalKey();

  bool _tutorialChecked = false;

  @override
  void initState() {
    super.initState();
    // Check for auto-closing monthly budget on init
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(transactionControllerProvider.notifier).checkAutoClose();
      // Tutorial check moved to builder to get correct context
    });
  }

  void _checkFirstRunAndStartTutorial(BuildContext context) async {
    final isar = ref.read(isarProvider);
    final settings = await isar.appSettings.where().findFirst();

    // Se não tiver config (primeira vez) ou tutorial não visto:
    if (settings == null || !settings.tutorialDashboardSeen) {
      // Use the passed context which is consistent with ShowCaseWidget
      ShowCaseWidget.of(context).startShowCase([
        _oneAvatarKey,
        _twoXpKey,
        _keyGrimoire,
        _keyInventory,
        _keyShop,
        _keyCrystal,
        _keyInfo,
        _fourFabKey,
      ]);
    }
  }

  void _completeTutorialQuest() async {
    final isar = ref.read(isarProvider);

    // Marca Dashboard como visto
    var settings = await isar.appSettings.where().findFirst();
    if (settings == null) {
      settings = AppSettings()..tutorialDashboardSeen = true;
    } else {
      settings.tutorialDashboardSeen = true;
      // Also set legacy flag to avoid confusion
      settings.tutorialSeen = true;
    }

    await isar.writeTxn(() async {
      await isar.appSettings.put(settings!);
    });

    final playerNotifier = ref.read(playerControllerProvider.notifier);

    // Dá XP grátis (Apenas se for a PRIMEIRA vez geral)
    // Para simplificar, damos XP a cada "capítulo" do tutorial completo?
    // Vamos dar XP de 'Onboarding' aqui.
    if (settings.tutorialProfileSeen == false) {
      // Basic simple check
      playerNotifier.addXP(25);
      playerNotifier.addCoins(5);
    }

    if (mounted) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("🎓 Capítulo 1 Completo!"),
          content: const Text(
            "Você conheceu a Base de Operações.\n\nPróxima etapa: O Espelho da Alma (Perfil).\nDeseja continuar o treinamento?",
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                // Fim por agora
              },
              child: const Text("Depois"),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                );
              },
              child: const Text("Vamos!"),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listen must be in the build method
    ref.listen(financialDiagnosisProvider, (previous, next) {
      next.whenData((diagnosis) {});
    });

    return ShowCaseWidget(
      onFinish: _completeTutorialQuest,
      builder: (innerContext) {
        // Trigger tutorial check with the inner context
        if (!_tutorialChecked) {
          _tutorialChecked = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _checkFirstRunAndStartTutorial(innerContext);
          });
        }

        final playerAsync = ref.watch(playerStreamProvider);
        final missionsAsync = ref.watch(todaysMissionsProvider);
        final diagnosisAsync = ref.watch(financialDiagnosisProvider);
        // activeDungeon removed as unused warning

        return Scaffold(
          backgroundColor: const Color(0xFF121212),
          body: SafeArea(
            child: Column(
              children: [
                // 1. HEADER (CHARACTER SHEET)
                Showcase(
                  key: _oneAvatarKey,
                  title: 'Hall do Herói',
                  description:
                      'Toque para ver Status, Títulos e Classe Social.',
                  child: _buildCharacterHeader(
                    context,
                    ref,
                    playerAsync,
                    diagnosisAsync,
                  ),
                ),

                // 2. TÍTULO DA SEÇÃO
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "QUEST BOARD",
                        style: TextStyle(
                          fontFamily: 'Press Start 2P',
                          fontSize: 14,
                          color: Colors.grey,
                          letterSpacing: 1.2,
                        ),
                      ),
                      Row(
                        children: [
                          Showcase(
                            key: _keyGrimoire,
                            title: 'Grimório',
                            description:
                                'Seus registros de hábitos e conquistas.\nOnde você escreve sua história.',
                            child: IconButton(
                              icon: const Icon(
                                Icons.menu_book,
                                color: Colors.purpleAccent,
                              ),
                              iconSize: 20,
                              tooltip: "Abrir Grimório",
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const GrimoireScreen(),
                                ),
                              ),
                            ),
                          ),
                          Showcase(
                            key: _keyInventory,
                            title: 'Inventário',
                            description: 'Veja seus itens e equipamentos.',
                            child: IconButton(
                              icon: const Icon(
                                Icons.backpack,
                                color: Colors.blueAccent,
                              ),
                              iconSize: 20,
                              tooltip: "Inventário",
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const InventoryScreen(),
                                ),
                              ),
                            ),
                          ),
                          Showcase(
                            key: _keyShop,
                            title: 'Mercador',
                            description: 'Troque suas moedas por recompensas.',
                            child: IconButton(
                              icon: const Icon(
                                Icons.store,
                                color: Colors.amber,
                              ),
                              iconSize: 20,
                              tooltip: "Mercador",
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ShopScreen(),
                                ),
                              ),
                            ),
                          ),
                          Showcase(
                            key: _keyCrystal,
                            title: 'Oráculo',
                            description:
                                'Consulte a IA para ajuda e sabedoria.',
                            child: IconButton(
                              icon: const Icon(
                                Icons.visibility,
                                color: Colors.cyanAccent,
                              ),
                              iconSize: 20,
                              tooltip: "Bola de Cristal",
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const CrystalBallScreen(),
                                ),
                              ),
                            ),
                          ),
                          Showcase(
                            key: _keyInfo,
                            title: 'Saber Oculto',
                            description: 'Aprenda sobre o Dopplergänger e Nyx.',
                            child: IconButton(
                              icon: const Icon(
                                Icons.info_outline,
                                color: Colors.grey,
                              ),
                              iconSize: 20,
                              tooltip: "Sobre",
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const AboutScreen(),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Sub-Header (Date & Refresh)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.purpleAccent.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.purpleAccent.withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_today,
                              size: 14,
                              color: Colors.purpleAccent,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              "HOJE: ${DateFormat('dd/MM').format(DateTime.now())}",
                              style: const TextStyle(
                                color: Colors.purpleAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh, color: Colors.grey),
                        iconSize: 18,
                        tooltip: "Forçar atualização de missões",
                        onPressed: () async {
                          final isar = ref.read(isarProvider);
                          await HabitService(isar).generateDailyMissions();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Protocolos verificados!'),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                // 3. LISTA DE MISSÕES
                Expanded(
                  child: missionsAsync.when(
                    data: (missions) {
                      if (missions.isEmpty) return _buildEmptyState();
                      return _buildTimelineList(context, ref, missions);
                    },
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (err, stack) => Center(child: Text('Erro: $err')),
                  ),
                ),
              ],
            ),
          ),

          // BOTÃO DE CRIAR NOVO HÁBITO
          floatingActionButton: Showcase(
            key: _fourFabKey,
            title: 'Agir',
            description: 'Crie Hábitos, Metas ou consulte o Oráculo.',
            child: FloatingActionButton(
              heroTag: "dashboard_fab",
              backgroundColor: const Color(0xFFBB86FC),
              child: const Icon(Icons.add, color: Colors.black),
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  backgroundColor: const Color(0xFF1E1E1E),
                  builder: (context) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        leading: const Icon(
                          Icons.repeat,
                          color: Colors.purpleAccent,
                        ),
                        title: const Text(
                          "Novo Hábito (Recorrente)",
                          style: TextStyle(color: Colors.white),
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const HabitCreationScreen(),
                            ),
                          );
                        },
                      ),
                      ListTile(
                        leading: const Icon(
                          Icons.flash_on,
                          color: Colors.redAccent,
                        ),
                        title: const Text(
                          "Quest Avulsa / Urgente",
                          style: TextStyle(color: Colors.white),
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          showDialog(
                            context: context,
                            builder: (_) => const AddMissionDialog(),
                          );
                        },
                      ),
                      ListTile(
                        leading: const Icon(
                          Icons.castle,
                          color: Colors.redAccent,
                        ),
                        title: const Text(
                          "Criar Dungeon (Raid)",
                          style: TextStyle(color: Colors.white),
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const DungeonCreationScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  // --- WIDGETS AUXILIARES ---

  Widget _buildCharacterHeader(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<Player?> playerAsync,
    AsyncValue<FinancialDiagnosis> diagnosisAsync,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E), // Fallback color
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        image: playerAsync.value?.backgroundPath != null
            ? DecorationImage(
                image: AssetImage(playerAsync.value!.backgroundPath!),
                fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(
                  Colors.black.withOpacity(0.3), // Darken for text readability
                  BlendMode.darken,
                ),
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: playerAsync.when(
        data: (player) {
          if (player == null)
            return _buildCreatePlayerButton(context); // Se não tem player, cria

          // Cálculo da % da barra de XP
          final xpPercent = (player.currentXP / player.xpToNextLevel).clamp(
            0.0,
            1.0,
          );

          return Column(
            children: [
              // Avatar e Nome
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      // Go to Profile instead of simple dialog
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ProfileScreen(),
                        ),
                      );
                    },
                    child: CircleAvatar(
                      radius: 30,
                      backgroundColor: player.avatarColor != null
                          ? Color(
                              int.parse(
                                    player.avatarColor!.replaceFirst('#', ''),
                                    radix: 16,
                                  ) +
                                  0xFF000000,
                            )
                          : Colors.purple,
                      backgroundImage: player.avatarPath != null
                          ? AssetImage(player.avatarPath!)
                          : null,
                      child: player.avatarPath == null
                          ? const Icon(
                              Icons.person,
                              size: 30,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          player.name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        // Status Display: Nível + Classe Social + Título
                        Row(
                          children: [
                            Text(
                              "Nível ${player.level}",
                              style: const TextStyle(color: Colors.grey),
                            ),
                            // Classe Social (do diagnóstico financeiro)
                            diagnosisAsync.whenData((diagnosis) {
                                  final socialClass = diagnosis.statusTitle;
                                  return Row(
                                    children: [
                                      const Text(
                                        " • ",
                                        style: TextStyle(color: Colors.grey),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _getClassColor(
                                            socialClass,
                                          ).withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                          border: Border.all(
                                            color: _getClassColor(
                                              socialClass,
                                            ).withOpacity(0.5),
                                            width: 1,
                                          ),
                                        ),
                                        child: Text(
                                          socialClass,
                                          style: TextStyle(
                                            color: _getClassColor(socialClass),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                }).value ??
                                const SizedBox.shrink(),
                            if (player.currentTitle.isNotEmpty) ...[
                              const Text(
                                " • ",
                                style: TextStyle(color: Colors.grey),
                              ),
                              Text(
                                player.currentTitle,
                                style: const TextStyle(color: Colors.grey),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  // NEW WALLET DISPLAY (Gold/Silver/Copper)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.amber.withOpacity(0.3)),
                    ),
                    child: _buildWalletRow(player.totalCopper),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // COMBO INDICATOR (se ativo)
              if (player.currentCombo > 0)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.orange, width: 2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.local_fire_department,
                        color: Colors.orange,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        "COMBO x${player.currentCombo}!",
                        style: const TextStyle(
                          color: Colors.orange,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

              // Barra de XP
              Showcase(
                key: _twoXpKey,
                title: 'Sua Evolução',
                description: 'Complete missões para ganhar XP.',
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        "XP ${player.currentXP.toInt()} / ${player.xpToNextLevel.toInt()}",
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.purpleAccent,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Text(
                      "Vitalidade 100%",
                      style: TextStyle(fontSize: 12, color: Colors.redAccent),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: xpPercent,
                  minHeight: 12,
                  backgroundColor: Colors.grey[800],
                  color: const Color(0xFFBB86FC),
                ),
              ),
            ],
          );
        },
        loading: () => const SizedBox(
          height: 150,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, s) => const Text("Erro ao carregar herói"),
      ),
    );
  }

  Widget _buildWalletRow(int totalCopper) {
    final gold = totalCopper ~/ 10000;
    final silver = (totalCopper % 10000) ~/ 100;
    final copper = totalCopper % 100;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (gold > 0) ...[
          Text(
            "$gold",
            style: const TextStyle(
              color: Colors.amber,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const Icon(Icons.circle, color: Colors.amber, size: 8),
          const SizedBox(width: 4),
        ],
        if (silver > 0 || gold > 0) ...[
          Text(
            "$silver",
            style: const TextStyle(
              color: Colors.grey,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const Icon(Icons.circle, color: Colors.grey, size: 8),
          const SizedBox(width: 4),
        ],
        Text(
          "$copper",
          style: const TextStyle(
            color: Color(0xFFCD7F32),
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
        const Icon(Icons.circle, color: Color(0xFFCD7F32), size: 8),
      ],
    );
  }

  Widget _buildTimelineList(
    BuildContext context,
    WidgetRef ref,
    List<Mission> missions,
  ) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: missions.length,
      itemBuilder: (context, index) {
        final mission = missions[index];
        final isLast = index == missions.length - 1;

        // Visual da Timeline
        String timeLabel = "--:--";
        if (mission.scheduledTime != null) {
          timeLabel = DateFormat('HH:mm').format(mission.scheduledTime!);
        } else {
          // Se for "Routine", tenta pegar tempo? Por enquanto "--:--"
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Coluna da Hora
              SizedBox(
                width: 50,
                child: Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: Text(
                    timeLabel,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Courier', // Monospace para alinhar
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Linha do tempo e Bolinha
              Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 22),
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: mission.isCompleted
                          ? Colors.grey
                          : (mission.isDailyBoss
                                ? Colors.red
                                : Colors.purpleAccent),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF121212),
                        width: 2,
                      ),
                      boxShadow: mission.isCompleted
                          ? null
                          : [
                              BoxShadow(
                                color:
                                    (mission.isDailyBoss
                                            ? Colors.red
                                            : Colors.purpleAccent)
                                        .withOpacity(0.5),
                                blurRadius: 6,
                              ),
                            ],
                    ),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(width: 2, color: Colors.grey[800]),
                    ),
                ],
              ),
              const SizedBox(width: 12),

              // Card da Missão
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _buildMissionCard(context, ref, mission),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMissionCard(
    BuildContext context,
    WidgetRef ref,
    Mission mission,
  ) {
    final isDone = mission.isCompleted;
    final color = mission.rank.color;
    final isBoss = mission.isDailyBoss;

    return Container(
      // Remove margin bottom here because padding is handled in timeline
      decoration: BoxDecoration(
        color: isDone
            ? Colors.black26
            : const Color(0xFF2C2C2C), // Fica escuro se completou
        borderRadius: BorderRadius.circular(12),
        border: isBoss
            ? Border.all(color: Colors.red, width: 2)
            : Border.all(color: isDone ? Colors.grey : color.withOpacity(0.5)),
        boxShadow: isBoss && !isDone
            ? [
                BoxShadow(
                  color: Colors.red.withOpacity(0.2),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: ListTile(
        onTap: () {
          ref.read(playerControllerProvider.notifier).completeMission(mission);
        },
        onLongPress: () {
          showDialog(
            context: context,
            builder: (context) => AddMissionDialog(missionToEdit: mission),
          );
        },
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: GestureDetector(
          onTap: () {
            ref
                .read(playerControllerProvider.notifier)
                .completeMission(mission);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: isDone ? Colors.green : Colors.transparent,
              border: Border.all(
                color: isDone ? Colors.green : Colors.grey,
                width: 2,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: isDone
                ? const Icon(Icons.check, size: 18, color: Colors.white)
                : null,
          ),
        ),
        title: Text(
          isBoss ? "🐸 ${mission.title}" : mission.title,
          style: TextStyle(
            color: isDone
                ? Colors.grey
                : (isBoss ? Colors.redAccent : Colors.white),
            decoration: isDone ? TextDecoration.lineThrough : null,
            fontWeight: isBoss ? FontWeight.w900 : FontWeight.bold,
          ),
        ),
        subtitle: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                mission.rank.name,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              "+${mission.isDailyBoss ? (mission.rank.baseXp ?? mission.xpReward) * 2 : (mission.rank.baseXp ?? mission.xpReward)} XP",
              style: TextStyle(
                color: isDone ? Colors.grey[700] : Colors.purpleAccent,
                fontSize: 12,
              ),
            ),
            if (mission.targetCount > 1) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.blueAccent.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.blueAccent.withOpacity(0.5)),
                ),
                child: Text(
                  "${mission.currentCount}/${mission.targetCount}",
                  style: const TextStyle(
                    color: Colors.blueAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        trailing: mission.requiresProof
            ? IconButton(
                icon: const Icon(Icons.mic, color: Colors.cyanAccent),
                onPressed: () {},
              )
            : null,
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.nightlight_round, size: 80, color: Colors.grey[800]),
          const SizedBox(height: 16),
          const Text(
            "Nenhuma missão ativa.",
            style: TextStyle(color: Colors.grey, fontSize: 18),
          ),
          const SizedBox(height: 8),
          const Text(
            "Use o botão + para criar novos protocolos.",
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildCreatePlayerButton(BuildContext context) {
    // Botão simples para inicializar o personagem se for a primeira vez
    return Center(
      child: ElevatedButton(
        onPressed: () {
          // Lógica rápida para criar player
          final isar = ProviderScope.containerOf(context).read(isarProvider);
          isar.writeTxn(() async {
            await isar.players.put(
              Player()
                ..name = "O Bardo Errante"
                ..level = 1
                ..currentXP = 0
                ..totalCopper = 100
                ..avatarPath = "assets/images/classes/BardoM.png",
            );
          });
        },
        child: const Text("Criar Personagem"),
      ),
    );
  }

  // Helpers para cores das classes sociais
  Color _getClassColor(String socialClass) {
    switch (socialClass.toLowerCase()) {
      case "camponês":
        return Colors.brown;
      case "mercador":
        return Colors.cyanAccent;
      case "nobre":
        return Colors.purpleAccent;
      case "soberano":
        return Colors.amber;
      default:
        return Colors.grey;
    }
  }
}
