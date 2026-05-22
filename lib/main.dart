import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'models/models.dart';
import 'models/item_model.dart';
import 'models/dungeon_model.dart';

import 'providers/isar_provider.dart';

// isarProvider agora está em providers/isar_provider.dart

import 'package:intl/date_symbol_data_local.dart';

import 'package:alarm/alarm.dart';
import 'services/alarm_service.dart';
import 'services/habit_service.dart';
import 'screens/alarm_screen.dart';
import 'screens/main_screen.dart';

// Global Key for Navigation (to open AlarmScreen from background/stream)
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  // Garante que a engine do Flutter esteja pronta antes de chamar código nativo
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa dados de formatação de data para a localidade padrão (e pt_BR)
  await initializeDateFormatting();

  // Inicializa o Alarm Service
  await AlarmService().init();

  // 2. Descobre onde salvar o banco de dados no dispositivo (Android/iOS)
  final dir = await getApplicationDocumentsDirectory();

  // 3. Abre o banco de dados com os schemas definidos
  final isar = await Isar.open(
    [
      AppSettingsSchema,
      PlayerSchema,
      GoalSchema,
      HabitSchema,
      MissionSchema,
      BudgetCategorySchema,
      GemTransactionSchema,
      AutoTagRuleSchema,
      GrimoireEntrySchema,
      RewardSchema,
      BudgetLineItemSchema,
      MonthlyBudgetHistorySchema,
      RoutineSchema,
      CreditCardSchema,
      SubscriptionSchema,
      IncomeCategorySchema,
      InvestmentCategorySchema,
      ItemSchema,
      DungeonSchema,
    ],
    directory: dir.path,
    inspector: true, // Permite ver o DB em tempo real no PC (ótimo para debug)
  );

  // Listen to Alarm Ringing
  Alarm.ringStream.stream.listen((alarmSettings) {
    // Navigate to Boss Battle
    navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (context) => AlarmScreen(alarmId: alarmSettings.id),
      ),
    );
  });

  // --- A MÁGICA ACONTECE AQUI ---
  // 1. Garante que o Player existe e está saudável
  final player = await isar.players.where().findFirst();
  if (player == null) {
    // Cria novo jogador
    final newPlayer = Player()
      ..name = "O Bardo Errante"
      ..level = 1
      ..currentXP = 0
      ..coins = 100
      ..avatarPath = "assets/images/classes/BardoM.png";
    await isar.writeTxn(() async {
      await isar.players.put(newPlayer);
    });
    print("✅ Game Master: Novo jogador criado.");
  } else {
    // Sanitização (Corrigir bugs de nível infinito/negativo)
    bool needsFix = false;

    /* 
    // 4. SANITIZAÇÃO DE DADOS (CORREÇÃO DE BUGS)
    // Limpeza de missões orfãs (protocolos deletados)
    // ⚠️ DESATIVADO: Deletava quests avulsas (One-off) incorretamente.
    await isar.writeTxn(() async {
      final orphansCount = await isar.missions
          .filter()
          .originHabitIsNull() // Sem pai
          .deleteAll();

      if (orphansCount > 0) {
        print(
          "🧹 Limpeza: $orphansCount missões orfãs foram removidas do sistema.",
        );
      }
    }); 
    */

    if (player.level < 1 || player.level > 1000) {
      print(
        "⚠️ Game Master: Nível corrompido detectado (${player.level}). Resetando para 1.",
      );
      player.level = 1;
      needsFix = true;
    }
    if (player.currentXP < 0 ||
        player.currentXP.isInfinite ||
        player.currentXP.isNaN ||
        player.currentXP > 1000000000) {
      print(
        "⚠️ Game Master: XP corrompido detectado (${player.currentXP}). Resetando para 0.",
      );
      player.currentXP = 0;
      needsFix = true;
    }

    // 5. SANITIZAÇÃO DE DINHEIRO E CONTADORES (Fix -922337203685477)
    if (player.totalCopper < 0) {
      print(
        "⚠️ Game Master: Cobre corrompido (${player.totalCopper}). Resetando.",
      );
      player.totalCopper = 0;
      needsFix = true;
    }
    if (player.totalWealth < 0) {
      print("⚠️ Game Master: Riqueza total corrompida. Resetando.");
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
      print("✅ Game Master: Jogador sanitizado com sucesso.");
    }
  }

  // 2. Inicializa o Game Master e roda a lógica do dia
  final habitService = HabitService(isar);
  await habitService.generateDailyMissions();
  // ------------------------------------

  // 4. Inicializa o app envolvendo-o no ProviderScope do Riverpod
  runApp(
    ProviderScope(
      overrides: [isarProvider.overrideWithValue(isar)],
      child: const LifeRpgApp(),
    ),
  );
}

class LifeRpgApp extends StatelessWidget {
  const LifeRpgApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey, // Set the global key
      title: 'Life RPG',
      debugShowCheckedModeBanner: false,
      // Tema Gamer Dark
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212), // Preto fosco
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFBB86FC), // Roxo Neon (XP)
          secondary: Color(0xFFFFD700), // Dourado (Coins)
          error: Color(0xFFCF6679), // Vermelho (Punição)
          surface: Color(0xFF1E1E1E),
        ),
        fontFamily:
            'RobotoMono', // Lembre-se de adicionar a fonte no pubspec.yaml depois
      ),
      home: const MainScreen(),
    );
  }
}
