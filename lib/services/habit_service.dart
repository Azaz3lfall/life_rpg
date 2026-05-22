import 'package:isar/isar.dart';
import 'package:flutter/material.dart'; // Para acessar DateUtils
import '../models/models.dart'; // Garanta que o caminho está certo para seu models.dart

class HabitService {
  final Isar isar;

  HabitService(this.isar);

  // O MÉTODO MÁGICO
  // Chama isso no main.dart para iniciar o dia
  Future<void> generateDailyMissions() async {
    // 1. Descobre que dia é hoje (zerando as horas para evitar bugs)
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);

    print(
      "🎲 Game Master: Iniciando protocolo diário para ${today.toString()}",
    );

    // 2. BUSCA SOMBRIA (Doppelgänger Logic)
    // Verifica missões de ontem (ou anteriores) que não foram completadas e não alimentaram a sombra ainda.
    // Limitamos a 7 dias para evitar penalidade massiva se o usuário ficar meses fora.
    final sevenDaysAgo = today.subtract(const Duration(days: 7));

    final missedMissions = await isar.missions
        .filter()
        .dateLessThan(today)
        .and()
        .dateGreaterThan(sevenDaysAgo)
        .and()
        .isCompletedEqualTo(false)
        .and()
        .hasFedShadowEqualTo(false)
        .findAll();

    if (missedMissions.isNotEmpty) {
      print(
        "👻 Doppelgänger: Encontrei ${missedMissions.length} falhas recentes. Alimentando a sombra...",
      );

      await isar.writeTxn(() async {
        final player = await isar.players.where().findFirst();
        if (player != null) {
          double penaltyXP = 0;
          for (final mission in missedMissions) {
            penaltyXP += 10.0; // Valor fixo por missão perdida
            mission.hasFedShadow = true;
            await isar.missions.put(mission);
          }

          // Aplica Penalty ao Player
          player.shadowXP += penaltyXP;
          double shadowMaxXP = player.shadowLevel * 100.0;

          while (player.shadowXP >= shadowMaxXP) {
            player.shadowXP -= shadowMaxXP;
            player.shadowLevel++;
            shadowMaxXP = player.shadowLevel * 100.0;
            print(
              "👻 DOPPELGÄNGER LEVEL UP! Agora Nível ${player.shadowLevel}",
            );
          }
          await isar.players.put(player);
        }
      });
    }

    // 2. Busca todos os hábitos ativos do tipo "Construir"
    // (Futuramente podemos filtrar por dias da semana aqui)
    final activeHabits = await isar.habits
        .filter()
        .typeEqualTo(HabitType.Build)
        .findAll();

    if (activeHabits.isEmpty) {
      print("📭 Game Master: Nenhum hábito ativo encontrado.");
      return;
    }

    int missionsGenerated = 0;

    // 3. Abre transação de escrita (Write Transaction)
    await isar.writeTxn(() async {
      for (final habit in activeHabits) {
        // 0. Verifica se o Hábito Deve Rodar Hoje
        final weekDayIndex =
            now.weekday - 1; // Segunda = 1 (DateTime) -> 0 (List)

        // Verifica se a lista weekDays foi migrada/inicializada. Se for vazia ou menor que 7, assume true.
        bool isDayActive = true;
        if (habit.weekDays.length == 7) {
          isDayActive = habit.weekDays[weekDayIndex];
        }

        if (!isDayActive) {
          print("🚫 Hábito '${habit.title}' descansa hoje. Pulando.");
          continue;
        }

        // VERIFICAÇÃO DE SEGURANÇA:
        // Já geramos missões para este hábito HOJE?
        final existingMissionsCount = await isar.missions
            .filter()
            .originHabit((q) => q.idEqualTo(habit.id))
            .and()
            .dateEqualTo(today)
            .count();

        if (existingMissionsCount > 0) {
          // Já existe missão criada hoje para este hábito
          continue;
        }

        print("🔨 Gerando missão consolidada para: ${habit.title}");

        final newMission = Mission()
          ..title = "${habit.title}"
          ..date = today
          ..xpReward = habit.xpReward
          ..rank = habit.rank
          ..isCompleted = false
          ..requiresProof = habit.requiresProof
          ..currentCount = 0
          ..targetCount = habit.frequencyPerDay; // Define o alvo (ex: 10)

        // Salva a missão
        await isar.missions.put(newMission);

        // Linka ao Hábito Pai
        newMission.originHabit.value = habit;
        await newMission.originHabit.save();

        missionsGenerated++;
      }
    });

    // 4. ROTINAS (Time-based Missions)
    await isar.writeTxn(() async {
      final routines = await isar.routines.where().findAll();

      for (final routine in routines) {
        // Verifica Dia da Semana
        final weekDayIndex = now.weekday - 1;
        if (weekDayIndex >= routine.weekDays.length ||
            !routine.weekDays[weekDayIndex]) {
          continue;
        }

        // Verifica Duplicidade (Missão já gerada hoje para essa rotina?)
        // Como Routine não tem link direto 'originRoutine' na Mission (ainda?),
        // vamos usar o Título + Data + IsarLink implícito se adicionarmos.
        // Por enquanto, vamos assumir que duplicidade é checada por Título + Data.
        // Idealmente: adicionar originRoutine em Mission.
        final exists =
            await isar.missions
                .filter()
                .titleEqualTo(routine.title)
                .dateEqualTo(today)
                .count() >
            0;

        if (exists) continue;

        print(
          "⏰ Gerando missão de rotina: ${routine.title} às ${routine.timeOfDay}",
        );

        // Parse Time
        final parts = routine.timeOfDay.split(":");
        final hour = int.tryParse(parts[0]) ?? 8;
        final minute = int.tryParse(parts.length > 1 ? parts[1] : "00") ?? 0;
        final scheduledTime = DateTime(
          now.year,
          now.month,
          now.day,
          hour,
          minute,
        );

        final newMission = Mission()
          ..title = routine.title
          ..date = today
          ..scheduledTime = scheduledTime
          ..xpReward =
              5 // Base XP for routines
          ..rank = MissionRank.E
          ..isCompleted = false;

        // Links
        newMission.originHabit.value = routine.originHabit.value;
        newMission.originGoal.value = routine.originGoal.value;

        await isar.missions.put(newMission);
        if (newMission.originHabit.value != null) {
          await newMission.originHabit.save();
        }
        missionsGenerated++;
      }
    });

    if (missionsGenerated > 0) {
      print(
        "✨ Game Master: $missionsGenerated novas missões adicionadas ao Quest Board!",
      );
      // AQUI SERIA O LUGAR PARA AGENDAR NOTIFICAÇÕES LOCAIS
    } else {
      print("✅ Game Master: Tudo em ordem. Nenhuma nova missão necessária.");
    }

    // 5. AUTO-FROG (Designar Chefe Diário Automaticamente)
    await _assignDailyBoss(today);
  }

  Future<void> _assignDailyBoss(DateTime today) async {
    // 1. Verifica se já existe um Boss hoje
    final bossCount = await isar.missions
        .filter()
        .dateEqualTo(today)
        .isDailyBossEqualTo(true)
        .count();

    if (bossCount > 0) return; // Já tem boss, não faz nada.

    // 2. Busca candidata a Boss (Maior Rank)
    // Ordem: SS > S > A > B > C (Ignora D e E pois são muito fáceis para Boss)
    final candidates = await isar.missions
        .filter()
        .dateEqualTo(today)
        .isCompletedEqualTo(false) // Apenas não completas
        .and()
        .group(
          (q) => q
              .rankEqualTo(MissionRank.SS)
              .or()
              .rankEqualTo(MissionRank.S)
              .or()
              .rankEqualTo(MissionRank.A)
              .or()
              .rankEqualTo(MissionRank.B)
              .or()
              .rankEqualTo(MissionRank.C),
        )
        .findAll();

    if (candidates.isEmpty) return; // Sem missões dignas de Boss

    // 3. Ordena para pegar a maior (Bubble sort ou sort list)
    candidates.sort(
      (a, b) => _getRankPower(b.rank).compareTo(_getRankPower(a.rank)),
    );

    final newBoss = candidates.first;

    // 4. Promove a Boss
    print(
      "🐸 Game Master: Designando '${newBoss.title}' como Chefe Diário (Auto-Frog).",
    );
    await isar.writeTxn(() async {
      newBoss.isDailyBoss = true;
      await isar.missions.put(newBoss);
    });
  }

  int _getRankPower(MissionRank rank) {
    switch (rank) {
      case MissionRank.SS:
        return 6;
      case MissionRank.S:
        return 5;
      case MissionRank.A:
        return 4;
      case MissionRank.B:
        return 3;
      case MissionRank.C:
        return 2;
      case MissionRank.D:
        return 1;
      case MissionRank.E:
        return 0;
      default:
        return 0;
    }
  }
}
