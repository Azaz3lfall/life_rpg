import 'package:isar/isar.dart';
import '../models/models.dart';

class AchievementService {
  final Isar isar;

  AchievementService(this.isar);

  // LISTA MESTRA DE TÍTULOS
  // Usando Records para estrutura leve
  final List<({String name, String rule, String description})> possibleTitles =
      [
        // Rank E
        (
          name: "Matador de Slimes",
          rule: "rank_e_10",
          description: "Completou 10 missões Rank E",
        ),
        (
          name: "Zelador do Nível 1",
          rule: "rank_e_50",
          description: "Completou 50 missões Rank E",
        ),

        // Rank D
        (
          name: "Caçador Novato",
          rule: "rank_d_10",
          description: "Completou 10 missões Rank D",
        ),
        (
          name: "Goblin Slayer",
          rule: "rank_d_25",
          description: "Completou 25 missões Rank D",
        ),

        // Rank C
        (
          name: "Veterano de Guerra",
          rule: "rank_c_20",
          description: "Completou 20 missões Rank C",
        ),
        (
          name: "Berserker",
          rule: "rank_c_50",
          description: "Completou 50 missões Rank C",
        ),

        // Rank B
        (
          name: "Espada da Justiça",
          rule: "rank_b_15",
          description: "Completou 15 missões Rank B",
        ),
        (
          name: "Comandante",
          rule: "rank_b_40",
          description: "Completou 40 missões Rank B",
        ),

        // Rank A
        (
          name: "Matador de Dragões",
          rule: "rank_a_10",
          description: "Completou 10 missões Rank A",
        ),
        (
          name: "Catástrofe Viva",
          rule: "rank_a_25",
          description: "Completou 25 missões Rank A",
        ),

        // Rank S
        (
          name: "Herói Nacional",
          rule: "rank_s_5",
          description: "Completou 5 missões Rank S",
        ),
        (
          name: "Rei Demônio",
          rule: "rank_s_15",
          description: "Completou 15 missões Rank S",
        ),

        // Rank SS
        (
          name: "God Slayer",
          rule: "rank_ss_1",
          description: "Completou 1 missão Rank SS",
        ),
        (
          name: "Onipotente",
          rule: "rank_ss_10",
          description: "Completou 10 missões Rank SS",
        ),

        // Riqueza
        (
          name: "Mercador",
          rule: "wealth_1000",
          description: "Acumulou 10 Pratas em riqueza",
        ),
        (
          name: "Magnata",
          rule: "wealth_10000",
          description: "Acumulou 1 Ouro em riqueza",
        ),
        (
          name: "Elon Musk",
          rule: "wealth_1000000",
          description: "Acumulou 100 Ouros em riqueza",
        ),

        // Consistência
        (
          name: "Iniciante Focado",
          rule: "streak_7",
          description: "Manteve ofensiva por 7 dias",
        ),
        (
          name: "Máquina de Vencer",
          rule: "streak_30",
          description: "Manteve ofensiva por 30 dias",
        ),
        (
          name: "Engolidor de Sapos",
          rule: "eat_frog_50",
          description: "Derrotou 50 Chefes Diários",
        ),
      ];

  Future<bool> checkAchievements(Player player) async {
    bool changed = false;
    List<String> newTitles = [];

    for (var title in possibleTitles) {
      if (player.unlockedTitles.contains(title.name)) continue;

      bool unlocked = false;

      // Parser das Regras
      if (title.rule == "rank_e_10")
        unlocked = player.countRankE >= 10;
      else if (title.rule == "rank_e_50")
        unlocked = player.countRankE >= 50;
      else if (title.rule == "rank_d_10")
        unlocked = player.countRankD >= 10;
      else if (title.rule == "rank_d_25")
        unlocked = player.countRankD >= 25;
      else if (title.rule == "rank_c_20")
        unlocked = player.countRankC >= 20;
      else if (title.rule == "rank_c_50")
        unlocked = player.countRankC >= 50;
      else if (title.rule == "rank_b_15")
        unlocked = player.countRankB >= 15;
      else if (title.rule == "rank_b_40")
        unlocked = player.countRankB >= 40;
      else if (title.rule == "rank_a_10")
        unlocked = player.countRankA >= 10;
      else if (title.rule == "rank_a_25")
        unlocked = player.countRankA >= 25;
      else if (title.rule == "rank_s_5")
        unlocked = player.countRankS >= 5;
      else if (title.rule == "rank_s_15")
        unlocked = player.countRankS >= 15;
      else if (title.rule == "rank_ss_1")
        unlocked = player.countRankSS >= 1;
      else if (title.rule == "rank_ss_10")
        unlocked = player.countRankSS >= 10;
      // Wealth (Regras baseadas em Cobre total acumulado)
      else if (title.rule == "wealth_1000")
        unlocked = player.totalWealth >= 1000;
      else if (title.rule == "wealth_10000")
        unlocked = player.totalWealth >= 10000;
      else if (title.rule == "wealth_1000000")
        unlocked = player.totalWealth >= 1000000;
      // Consistência
      else if (title.rule == "streak_7")
        unlocked = player.currentStreak >= 7;
      else if (title.rule == "streak_30")
        unlocked = player.currentStreak >= 30;
      else if (title.rule == "eat_frog_50")
        unlocked = player.frogsEaten >= 50;

      if (unlocked) {
        // Precisamos criar uma nova lista pq a do Isar pode ser imutável/fixa
        final currentTitles = player.unlockedTitles.toList();
        currentTitles.add(title.name);
        player.unlockedTitles = currentTitles;

        newTitles.add(title.name);
        changed = true;
      }
    }

    // O chamador (PlayerNotifier) deve salvar o player se changed for true
    return changed;
  }
}
