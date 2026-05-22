import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/models.dart';
import '../providers/player_provider.dart';
import '../providers/isar_provider.dart';
import '../providers/financial_provider.dart';

import 'package:showcaseview/showcaseview.dart';
import 'shop_screen.dart';
import 'avatar_selection_dialog.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final GlobalKey _keyAvatar = GlobalKey();
  final GlobalKey _keyWallet = GlobalKey();
  final GlobalKey _keyAttributes = GlobalKey();

  bool _tutorialChecked = false;

  void _checkTutorial(BuildContext context) async {
    final isar = ref.read(isarProvider);
    final settings = await isar.appSettings.where().findFirst();
    if (settings != null && !settings.tutorialProfileSeen && context.mounted) {
      ShowCaseWidget.of(
        context,
      ).startShowCase([_keyAvatar, _keyWallet, _keyAttributes]);
    }
  }

  void _completeTutorial() async {
    final isar = ref.read(isarProvider);
    var settings = await isar.appSettings.where().findFirst();
    if (settings != null) {
      settings.tutorialProfileSeen = true;
      await isar.writeTxn(() async {
        await isar.appSettings.put(settings);
      });
    }

    if (mounted) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("🎓 Capítulo 2 Completo!"),
          content: const Text(
            "Você entendeu quem você é (e quem é sua Sombra).\n\nPróxima etapa: O Mercado (Loja).\nDeseja continuar?",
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
                  MaterialPageRoute(builder: (_) => const ShopScreen()),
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
    final playerAsync = ref.watch(playerStreamProvider);
    final diagnosisAsync = ref.watch(financialDiagnosisProvider);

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
            title: const Text(
              "Perfil do Jogador",
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.purpleAccent),
                tooltip: "Editar Perfil",
                onPressed: () {
                  final player = playerAsync.value;
                  if (player != null) {
                    showDialog(
                      context: context,
                      builder: (_) => AvatarSelectionDialog(
                        currentName: player.name,
                        currentAvatar: player.avatarPath,
                        currentBackground: player.backgroundPath,
                        currentAvatarColor: player.avatarColor,
                      ),
                    );
                  }
                },
              ),
            ],
          ),
          body: playerAsync.when(
            data: (player) {
              if (player == null)
                return const Center(child: Text("Jogador não encontrado"));

              return diagnosisAsync.when(
                data: (diagnosis) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        // 1. AVATAR & TÍTULO & STATUS FINANCEIRO
                        Showcase(
                          key: _keyAvatar,
                          title: 'Sua Identidade',
                          description:
                              'Aqui você vê seu Avatar e Nível.\nCuidado com a Sombra (Dopplergänger) se não cumprir seus deveres.',
                          child: _buildAvatarSection(
                            context,
                            ref,
                            player,
                            diagnosis.statusTitle,
                          ),
                        ),

                        const SizedBox(height: 10),

                        // XP BAR
                        _buildXPBar(player),

                        const SizedBox(height: 30),

                        // 2. CARTEIRA (MOEDAS RPG)
                        Showcase(
                          key: _keyWallet,
                          title: 'Finanças Reais',
                          description:
                              'Suas economias da vida real viram Ouro e Prata aqui.\nEconomize para ficar rico no jogo.',
                          child: _buildDetailedWallet(player.totalCopper),
                        ),

                        const SizedBox(height: 30),

                        // RADAR CHART (Atributos)
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            "Atributos",
                            style: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 15),
                        Showcase(
                          key: _keyAttributes,
                          title: 'Seus Atributos',
                          description:
                              'Força, Intelecto e Disciplina.\nEles crescem conforme suas missões.',
                          child: _buildAttributesRadar(player),
                        ),
                        const SizedBox(height: 30),

                        // 3. ESTATÍSTICAS DE COMBATE
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            "Histórico de Combate",
                            style: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 15),
                        _buildStatsGrid(player),

                        const SizedBox(height: 30),

                        // 4. GALERIA DE PLACAS
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            "Galeria de Honra",
                            style: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 15),
                        _buildBadgesGallery(player),
                      ],
                    ),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => const Center(
                  child: Text("Erro ao carregar dados financeiros"),
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Erro: $err')),
          ),
        );
      },
    );
  }

  // --- SEÇÃO 1: AVATAR E SELETOR DE TÍTULO ---
  Widget _buildAvatarSection(
    BuildContext context,
    WidgetRef ref,
    Player player,
    String socialClass, // Ex: "MERCADOR"
  ) {
    return Column(
      children: [
        // Avatar com Doppelgänger (Stack)
        Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            // DOPPELGÄNGER (Sombra)
            if (player.shadowLevel > 0)
              Positioned(
                right: -20,
                bottom: 10,
                child: GestureDetector(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: Colors.grey[900],
                        title: const Text(
                          "O Doppelgänger",
                          style: TextStyle(color: Colors.deepPurpleAccent),
                        ),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.psychology_alt,
                              size: 60,
                              color: Colors.deepPurple,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              "Nível de Sombra: ${player.shadowLevel}",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              "XP Sombrio: ${player.shadowXP.toInt()} / ${(player.shadowLevel * 100).toInt()}",
                              style: const TextStyle(color: Colors.grey),
                            ),
                            const SizedBox(height: 15),
                            const Text(
                              "Ele se alimenta de sua procrastinação.\nQuanto maior o nível, mais ele pesará em sua mente.",
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text("Fechar"),
                          ),
                        ],
                      ),
                    );
                  },
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withOpacity(0.6),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.deepPurple.withOpacity(0.5),
                          blurRadius: 15,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Opacity(
                      opacity: (0.3 + (player.shadowLevel * 0.1)).clamp(
                        0.0,
                        1.0,
                      ),
                      child: player.avatarPath != null
                          ? CircleAvatar(
                              backgroundColor: Colors.black,
                              backgroundImage: AssetImage(player.avatarPath!),
                              radius: 40,
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.black.withOpacity(
                                    0.5,
                                  ), // Darken
                                ),
                              ),
                            )
                          : const Icon(
                              Icons.person_outline,
                              color: Colors.deepPurple,
                              size: 40,
                            ),
                    ),
                  ),
                ),
              ),

            // Avatar Principal
            GestureDetector(
              onTap: () {
                showDialog(
                  context: context,
                  builder: (_) => AvatarSelectionDialog(
                    currentName: player.name,
                    currentAvatar: player.avatarPath,
                    currentBackground: player.backgroundPath,
                    currentAvatarColor: player.avatarColor,
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.purpleAccent, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.purple.withOpacity(0.5),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: player.avatarColor != null
                      ? Color(
                          int.parse(
                                player.avatarColor!.replaceFirst('#', ''),
                                radix: 16,
                              ) +
                              0xFF000000,
                        )
                      : Colors.black,
                  backgroundImage: player.avatarPath != null
                      ? AssetImage(player.avatarPath!)
                      : null,
                  child: player.avatarPath == null
                      ? const Icon(Icons.person, size: 60, color: Colors.white)
                      : null,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),

        // Nome
        Text(
          player.name,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),

        // STATUS SOCIAL
        Container(
          margin: const EdgeInsets.only(top: 5),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.green.withOpacity(0.5)),
          ),
          child: Text(
            socialClass,
            style: const TextStyle(
              color: Colors.greenAccent,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
        ),

        // Título Equipado
        GestureDetector(
          onTap: () => _showTitleSelector(context, ref, player),
          child: Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.amber.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.amber.withOpacity(0.5)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.emoji_events, size: 16, color: Colors.amber),
                const SizedBox(width: 8),
                Text(
                  player.currentTitle,
                  style: const TextStyle(
                    color: Colors.amber,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.arrow_drop_down, color: Colors.amber),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildXPBar(Player player) {
    double percent = 0.0;
    if (player.xpToNextLevel > 0) {
      percent = (player.currentXP / player.xpToNextLevel).clamp(0.0, 1.0);
    }

    return Column(
      children: [
        Text(
          "Nível ${player.level}",
          style: const TextStyle(
            color: Colors.white70,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        LinearPercentIndicator(
          lineHeight: 14.0,
          percent: percent,
          center: Text(
            "${player.currentXP.toInt()} / ${player.xpToNextLevel.toInt()} XP",
            style: const TextStyle(fontSize: 10.0, color: Colors.white),
          ),
          barRadius: const Radius.circular(7),
          backgroundColor: Colors.grey[800],
          progressColor: Colors.purpleAccent,
          animation: true,
        ),
      ],
    );
  }

  // --- SEÇÃO 2: CARTEIRA DETALHADA ---
  Widget _buildDetailedWallet(int totalCopper) {
    final gold = totalCopper ~/ 10000;
    final remainingSilver = totalCopper % 10000;
    final silver = remainingSilver ~/ 100;
    final copper = remainingSilver % 100;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.amber.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          const Text(
            "RECOMPENSAS (RPG)",
            style: TextStyle(
              color: Colors.amber,
              fontSize: 10,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildCoinColumn("Ouro", gold, Colors.amber),
              _buildCoinColumn("Prata", silver, Colors.grey),
              _buildCoinColumn("Cobre", copper, const Color(0xFFCD7F32)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCoinColumn(String label, int value, Color color) {
    return Column(
      children: [
        Icon(Icons.circle, color: color, size: 24),
        const SizedBox(height: 8),
        Text(
          "$value",
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
      ],
    );
  }

  // --- SEÇÃO 2.5: RADAR CHART ---
  Widget _buildAttributesRadar(Player player) {
    // Escala máxima (pode ser dinâmico, mas vamos fixar em 100 por enquanto)
    double maxVal = 100;
    if (player.strength > maxVal) maxVal = player.strength;
    if (player.intellect > maxVal) maxVal = player.intellect;
    if (player.discipline > maxVal) maxVal = player.discipline;
    if (maxVal == 0) maxVal = 100;

    return SizedBox(
      height: 200,
      child: RadarChart(
        RadarChartData(
          tickCount: 1,
          ticksTextStyle: const TextStyle(color: Colors.transparent),
          gridBorderData: BorderSide(color: Colors.white.withOpacity(0.1)),
          titlePositionPercentageOffset: 0.2,
          titleTextStyle: const TextStyle(color: Colors.white, fontSize: 12),
          radarBackgroundColor: Colors.transparent,
          borderData: FlBorderData(show: false),
          radarBorderData: const BorderSide(color: Colors.white24),
          getTitle: (index, angle) {
            switch (index) {
              case 0:
                return RadarChartTitle(
                  text: 'Força\n${player.strength.toInt()}',
                );
              case 1:
                return RadarChartTitle(
                  text: 'Intelecto\n${player.intellect.toInt()}',
                );
              case 2:
                return RadarChartTitle(
                  text: 'Disciplina\n${player.discipline.toInt()}',
                );
              default:
                return const RadarChartTitle(text: '');
            }
          },
          dataSets: [
            RadarDataSet(
              fillColor: Colors.purpleAccent.withOpacity(0.4),
              borderColor: Colors.purpleAccent,
              entryRadius: 3,
              dataEntries: [
                RadarEntry(value: player.strength),
                RadarEntry(value: player.intellect),
                RadarEntry(value: player.discipline),
              ],
            ),
          ],
          radarShape: RadarShape.polygon,
        ),
      ),
    );
  }

  // --- SEÇÃO 3: ESTATÍSTICAS (GRID) ---

  Widget _buildStatsGrid(Player player) {
    final stats = [
      {'rank': MissionRank.E, 'val': player.countRankE},
      {'rank': MissionRank.D, 'val': player.countRankD},
      {'rank': MissionRank.C, 'val': player.countRankC},
      {'rank': MissionRank.B, 'val': player.countRankB},
      {'rank': MissionRank.A, 'val': player.countRankA},
      {'rank': MissionRank.S, 'val': player.countRankS},
      {'rank': MissionRank.SS, 'val': player.countRankSS},
      // Special case for Frogs
      {'isFrog': true, 'val': player.frogsEaten},
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3, // 3 cols fits better for badges
        childAspectRatio: 0.8, // Taller for image + text
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: stats.length,
      itemBuilder: (context, index) {
        final stat = stats[index];
        final isFrog = stat['isFrog'] == true;
        final val = stat['val'] as int;

        String imagePath;
        if (isFrog) {
          imagePath = "assets/images/ranks/eat_that_frog.png";
        } else {
          final rank = stat['rank'] as MissionRank;
          imagePath = rank.badgeImagePath;
        }

        return Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Image.asset(
                  imagePath,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) =>
                      const Icon(Icons.broken_image, color: Colors.grey),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                "x$val",
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- SEÇÃO 4: GALERIA DE PLACAS ---
  Widget _buildBadgesGallery(Player player) {
    return SizedBox(
      height: 110,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: MissionRank.values.length,
        separatorBuilder: (_, __) => const SizedBox(width: 15),
        itemBuilder: (context, index) {
          final rank = MissionRank.values[index];
          int count = switch (rank) {
            MissionRank.E => player.countRankE,
            MissionRank.D => player.countRankD,
            MissionRank.C => player.countRankC,
            MissionRank.B => player.countRankB,
            MissionRank.A => player.countRankA,
            MissionRank.S => player.countRankS,
            MissionRank.SS => player.countRankSS,
          };

          bool isUnlocked = count > 0;

          return Column(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: isUnlocked ? rank.color : Colors.grey[800]!,
                  ),
                  borderRadius: BorderRadius.circular(10),
                  color: isUnlocked ? null : Colors.black,
                  image: isUnlocked
                      ? DecorationImage(
                          image: AssetImage(rank.badgeImagePath),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: !isUnlocked
                    ? const Icon(Icons.lock, color: Colors.grey)
                    : null,
              ),
              const SizedBox(height: 5),
              Text(
                rank.name,
                style: TextStyle(
                  fontSize: 12,
                  color: rank.color,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                "x$count",
                style: TextStyle(fontSize: 10, color: Colors.grey[400]),
              ),
            ],
          );
        },
      ),
    );
  }

  // --- MODAL DE SELEÇÃO DE TÍTULO ---
  void _showTitleSelector(BuildContext context, WidgetRef ref, Player player) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Escolha seu Título",
                style: TextStyle(
                  fontSize: 20,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              if (player.unlockedTitles.isEmpty)
                const Text(
                  "Nenhum título desbloqueado ainda. Vá completar missões!",
                  style: TextStyle(color: Colors.grey),
                ),

              ...player.unlockedTitles.map(
                (title) => ListTile(
                  leading: Icon(
                    Icons.star,
                    color: title == player.currentTitle
                        ? Colors.purpleAccent
                        : Colors.amber,
                  ),
                  title: Text(
                    title,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: title == player.currentTitle
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  trailing: title == player.currentTitle
                      ? const Icon(Icons.check, color: Colors.purpleAccent)
                      : null,
                  onTap: () async {
                    final isar = ref.read(isarProvider);
                    await isar.writeTxn(() async {
                      final players = await isar.players.where().findAll();
                      final freshPlayer = players.firstOrNull;
                      if (freshPlayer != null) {
                        freshPlayer.currentTitle = title;
                        await isar.players.put(freshPlayer);
                      }
                    });
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
