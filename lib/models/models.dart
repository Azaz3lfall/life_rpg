import 'package:isar/isar.dart';

part 'models.g.dart';

// ==========================================
// A. USER / PLAYER
// ==========================================
@collection
class Player {
  Id id = Isar.autoIncrement;

  int currentLevel = 1;

  double currentXP = 0.0;

  @ignore
  double get xpToNextLevel => currentLevel * 100.0;

  int coins = 0; // Moedas para gastar na loja

  double currentHP = 100.0;
  double maxHP = 100.0;

  // --- TESOURARIA (Phase 2) ---
  double totalWealth = 0.0; // Patrimônio Acumulado (Gemas Reais)
}

// ==========================================
// B. MISSION (Missões do Dia)
// ==========================================
enum MissionType { Main, Secondary, Bonus }

@collection
class Mission {
  Id id = Isar.autoIncrement;
  late String title;
  @enumerated
  late MissionType type;
  bool isCompleted = false;
  late DateTime date;
}

// ==========================================
// C. HABIT (Hábitos Recorrentes)
// ==========================================
@collection
class Habit {
  Id id = Isar.autoIncrement;
  late String title;
  int xpReward = 10;
  int xpPenalty = 20;
  bool isPositive = true;
  int currentStreak = 0;
  DateTime? lastCompletedDate;
}

// ==========================================
// D. REWARD (Loja & Loot Boxes)
// ==========================================
@collection
class Reward {
  Id id = Isar.autoIncrement;
  late String title;
  int cost = 50;
  bool isLootBox = false;
  List<String>? lootBoxItems;
}

// ==========================================
// E. GEM TRANSACTION (Tesouraria)
// ==========================================
enum TransactionType { Expense, Income, Investment }

@collection
class GemTransaction {
  Id id = Isar.autoIncrement;
  late String title;
  late double amount; // +Positivo ou -Negativo
  late DateTime date;

  @enumerated
  TransactionType type = TransactionType.Expense;
}

// ==========================================
// F. GOAL (Metas de Longo Prazo)
// ==========================================
@collection
class Goal {
  Id id = Isar.autoIncrement;

  late String title; // Ex: "Comprar Gemini Advanced"
  String? description;

  double targetValue = 100.0;
  double currentValue = 0.0;

  late String unit; // "R$", "%", "Kg", "Livros"

  bool isCompleted = false;

  String? linkedTag;
}

// ==========================================
// G. GRIMOIRE (Diário de Voz/Texto)
// ==========================================
@collection
class GrimoireEntry {
  Id id = Isar.autoIncrement;

  late String title;
  String? content;

  String? audioPath; // Caminho local do arquivo .m4a
  late DateTime date;
}
