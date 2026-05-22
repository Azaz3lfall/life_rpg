import 'package:isar/isar.dart';
import 'package:flutter/material.dart'; // Needed for Colors

import '../models/item_model.dart';
import '../models/item_model.dart';
part 'models.g.dart';

@collection
class AppSettings {
  Id id = Isar.autoIncrement; // Usually just 1 instance
  bool tutorialSeen = false; // Legacy/General
  bool tutorialDashboardSeen = false;
  bool tutorialProfileSeen = false;
  bool tutorialShopSeen = false;
  bool tutorialGrimoireSeen = false;
  bool tutorialCrystalBallSeen = false;
}

// ==========================================
// ⚔️ RANK SYSTEM (Mission Difficulty)
// ==========================================
enum MissionRank { E, D, C, B, A, S, SS }

extension MissionRankExtension on MissionRank {
  String get label => switch (this) {
    MissionRank.E => 'Rank E (Slime)',
    MissionRank.D => 'Rank D (Goblin)',
    MissionRank.C => 'Rank C (Orc)',
    MissionRank.B => 'Rank B (Knight)',
    MissionRank.A => 'Rank A (Dragon)',
    MissionRank.S => 'Rank S (Demon)',
    MissionRank.SS => 'Rank SS (God)',
  };

  int get baseXp => switch (this) {
    MissionRank.E => 5,
    MissionRank.D => 10,
    MissionRank.C => 25,
    MissionRank.B => 50,
    MissionRank.A => 100,
    MissionRank.S => 500,
    MissionRank.SS => 10000,
  };

  // Recompensa em Cobre (Base da economia)
  // 100 Cobre = 1 Prata | 100 Prata = 1 Ouro
  int get copperReward => switch (this) {
    MissionRank.E => 50,
    MissionRank.D => 200,
    MissionRank.C => 1000,
    MissionRank.B => 5000,
    MissionRank.A => 10000,
    MissionRank.S => 100000,
    MissionRank.SS => 1000000,
  };

  Color get color => switch (this) {
    MissionRank.E => Colors.grey,
    MissionRank.D => Colors.green[600]!,
    MissionRank.C => Colors.blue[600]!,
    MissionRank.B => Colors.purple[600]!,
    MissionRank.A => Colors.orange[800]!,
    MissionRank.S => Colors.red[800]!,
    MissionRank.SS => const Color(0xFFFFD700), // Dourado
  };

  // Caminho para os Assets (Badges)
  String get badgeImagePath => switch (this) {
    MissionRank.E => "assets/images/ranks/Rank_E_Slime.png",
    MissionRank.D => "assets/images/ranks/Rank_D_Goblin.png",
    MissionRank.C => "assets/images/ranks/Rank_C_Orc.png",
    MissionRank.B => "assets/images/ranks/Rank_B_Knight.png",
    MissionRank.A => "assets/images/ranks/Rank_A_Dragon.png",
    MissionRank.S => "assets/images/ranks/Rank_S_Demon_Lord.png",
    MissionRank.SS => "assets/images/ranks/Rank_SS_God.png",
  };
}

// ==========================================
// 👤 PLAYER (Seu Avatar e Status)
// ==========================================
@collection
class Player {
  Id id = Isar.autoIncrement;

  late String name; // Ex: "Wilson, o Mago"
  String? avatarPath; // Caminho da imagem do avatar selected
  String? avatarColor; // Cor de fundo do avatar (Hex)
  String? backgroundPath; // Caminho da imagem de fundo
  int level = 1;
  double currentXP = 0.0;

  // Atributos RPG (Calculados pelos hábitos)
  double strength = 0;
  double intellect = 0;
  double discipline = 0;

  // DOPPELGÄNGER (SHADOW SELF)
  int shadowLevel = 1;
  double shadowXP = 0.0;
  // Getter for max XP logic or fixed? Using getter in provider usually, but handy here.
  // We'll calculate it dynamically in logic, but storing it helps Isar? No need.
  // Just store current XP and Level. Max XP is formula: level * 100 or similar.

  // Tesouraria (Patrimônio Total Real)
  double totalNetWorth = 0.0;

  // ECONOMIA RPG
  // Substituindo 'coins' por 'totalCopper' para maior precisão
  // Se já existia 'coins' no DB, o Isar pode ignorar se não migrarmos,
  // mas vamos iniciar um novo padrão.
  int totalCopper = 0;
  double totalWealth = 0.0; // Acumulado vitalício (para Conquistas)

  // TÍTULOS & CONQUISTAS
  String currentTitle = "Novato";
  List<String> unlockedTitles = ["Novato"];

  // CLASSE SOCIAL (Calculada pela Tesouraria)
  String? socialClass; // Ex: "Camponês", "Mercador", "Nobre", "Soberano"

  // Inventário de Itens (Drops & Shop)
  final inventory = IsarLinks<Item>();

  // ESTATÍSTICAS (Counters)
  int countRankE = 0;
  int countRankD = 0;
  int countRankC = 0;
  int countRankB = 0;
  int countRankA = 0;
  int countRankS = 0;
  int countRankSS = 0;

  int frogsEaten = 0; // Daily Bosses defeated
  int totalMissionsCompleted = 0;

  // ITENS ESPECIAIS (Consumíveis)
  int icelosRunes = 0; // Runas de Soneca

  int currentStreak = 0;
  int maxStreak = 0;

  // COMBO SYSTEM (Kill Streak)
  DateTime? lastMissionCompletedAt; // Timestamp da última missão completada
  int currentCombo = 0; // Multiplicador de combo atual (0 = sem combo)

  // ORÇAMENTO & REGRAS DE GASTO
  double fixedMonthlyIncome = 0.0;
  double fixedMonthlyExpenses = 0.0;
  double targetSavingsRate = 0.2; // 20%
  bool superfluousSpendPermission = false; // Comprou a permissão na loja?

  // Getters para facilitar a UI
  // Getters para facilitar a UI
  // @ignore (Removed: Isar ignores getters by default)
  double get xpToNextLevel => level * 100.0;

  // Alias para compatibilidade antiga se necessário, ou lógica de display
  // Alias para compatibilidade antiga se necessário, ou lógica de display
  // @ignore
  int get coins => totalCopper;

  // @ignore
  set coins(int val) => totalCopper = val;
}

// ==========================================
// 🎯 GOAL (Metas de Longo Prazo / Main Quests)
// ==========================================
@collection
class Goal {
  Id id = Isar.autoIncrement;

  late String title; // "Viagem França 2027"
  String? description;
  String? photoUrl; // Para ficar bonito na UI

  double targetValue = 100.0; // Ex: R$ 10.000 ou 100%
  double currentValue = 0.0;
  String unit = "%"; // "R$", "Kg", "%"

  @enumerated
  MissionRank rank = MissionRank.E;

  bool isCompleted = false;
  DateTime? deadline;

  // Link Reverso: Quais hábitos alimentam essa meta?
  @Backlink(to: 'goal')
  final linkedHabits = IsarLinks<Habit>();

  // NOVO: Link para missões pontuais (Sub-quests) dessa meta
  @Backlink(to: 'originGoal')
  final subQuests = IsarLinks<Mission>();

  // NOVO: Rotinas ligadas a essa meta
  @Backlink(to: 'originGoal')
  final routines = IsarLinks<Routine>();
}

// ==========================================
// 🔄 HABIT (O "Molde" das Missões)
// ==========================================
@collection
class Habit {
  Id id = Isar.autoIncrement;

  late String title; // "Beber Água"

  @enumerated
  HabitType type = HabitType.Build; // Construir ou Largar

  // Configuração do "Game Master"
  int frequencyPerDay = 1; // Quantas missões gerar por dia?

  // Lista de 7 boleanos (Segunda a Domingo)
  // [true, true, true, true, true, true, true] = Todo dia
  List<bool> weekDays = List.filled(7, true);

  // Gamificação
  String difficulty = 'Normal'; // Fácil, Normal, Hardcore
  @enumerated
  MissionRank rank = MissionRank.E;

  int xpReward = 10;
  int hpPenalty = 20;

  // Streak
  int currentStreak = 0;

  // Helper
  @ignore
  bool get isPositive => type == HabitType.Build;

  // Psicologia (Habit Stacking)
  String? triggerText; // "Após escovar os dentes..."

  // Confirmação
  bool requiresProof = false;

  // Link Opcional: Esse hábito ajuda qual Meta?
  final goal = IsarLink<Goal>();

  // Link Reverso: Missões geradas por este hábito
  @Backlink(to: 'originHabit')
  final generatedMissions = IsarLinks<Mission>();

  // Link Reverso: Rotinas deste hábito
  @Backlink(to: 'originHabit')
  final routines = IsarLinks<Routine>();
}

enum HabitType { Build, Quit }

// ==========================================
// ⚔️ MISSION (A Tarefa do Dia)
// ==========================================
@collection
class Mission {
  Id id = Isar.autoIncrement;

  late String title;
  late DateTime date; // Data exata da missão
  bool isCompleted = false;

  @enumerated
  MissionRank rank = MissionRank.E; // Novo sistema de Rank

  bool isDailyBoss = false; // "Eat That Frog"

  // DOPPELGÄNGER TRACKING
  bool hasFedShadow = false; // Se essa falha já alimentou a sombra

  // CONTADOR: Para hábitos de repetição (ex: beber 8 copos d'água)
  int currentCount = 0;
  int targetCount = 1; // Padrão é 1 vez

  // Pode manter xpReward como override manual ou usar o do Rank
  int xpReward = 10;

  // Prova de Trabalho (Grimório)
  bool requiresProof = false;
  String? proofPhotoPath;
  String? proofAudioPath; // Para o relato de voz
  String? proofText; // Diário escrito

  // De onde veio essa missão? (Pode vir de um Hábito OU de uma Meta)
  final originHabit = IsarLink<Habit>();

  // NOVO: Link com a Meta (Main Quest)
  final originGoal = IsarLink<Goal>();

  // NOVO: Data Limite (Para quests avulsas não desaparecerem)
  DateTime? expiryDate;

  // NOVO: Horário Agendado
  DateTime? scheduledTime; // Ex: 2026-01-09 08:00:00
}

// ==========================================
// ⏰ ROUTINE (Agendamento de Hábitos)
// ==========================================
@collection
class Routine {
  Id id = Isar.autoIncrement;

  late String title; // "Treino Matinal"

  // Horário (Armazenado como minutos desde meia-noite ou String HH:mm)
  // Vamos usar String para facilitar leitura: "08:00"
  late String timeOfDay;

  // Dias da semana
  List<bool> weekDays = List.filled(7, true);

  // Links
  final originHabit = IsarLink<Habit>();
  final originGoal = IsarLink<Goal>();
}

// ==========================================
// 💰 TESOURARIA (Sistema Financeiro)
// ==========================================
@collection
class BudgetCategory {
  Id id = Isar.autoIncrement;
  late String name; // "Casa", "Lazer", "Transporte"
  double budgetLimit = 0.0; // Teto de gastos (R$)
  String colorHex = "#FFD700"; // Cor para o gráfico
  String iconName = "help_outline"; // Nome do ícone (Material Icons)

  @Backlink(to: 'category')
  final transactions = IsarLinks<GemTransaction>();
}

@collection
class IncomeCategory {
  Id id = Isar.autoIncrement;
  late String name; // "Salário", "Renda Extra"
  String colorHex = "#4CAF50";
  String iconName = "account_balance_wallet";

  @Backlink(to: 'incomeCategory')
  final transactions = IsarLinks<GemTransaction>();
}

@collection
class InvestmentCategory {
  Id id = Isar.autoIncrement;
  late String name; // "CDB", "Poupança", "Ações"
  String colorHex = "#2196F3";
  String iconName = "trending_up";

  @Backlink(to: 'investmentCategory')
  final transactions = IsarLinks<GemTransaction>();
}

enum ExpenseType {
  Necessary, // Necessária (Não tira XP)
  Unforeseen, // Imprevisto (Não tira XP)
  Superfluous, // Supérflua (Tira XP se não tiver permissão)
}

@collection
class GemTransaction {
  Id id = Isar.autoIncrement;

  late String title; // "Uber", "Mercado"
  late double amount;
  late DateTime date;

  @enumerated
  TransactionType type = TransactionType.Expense;

  // Detalhamento de Despesas
  @enumerated
  ExpenseType expenseType = ExpenseType.Necessary;

  bool isFixedCost = false; // Se for Conta Fixa (Conta Paga) -> Dá XP

  // Categoria do gasto (só para Expense)
  final category = IsarLink<BudgetCategory>();

  // Categoria da receita (só para Income)
  final incomeCategory = IsarLink<IncomeCategory>();

  // Categoria do investimento (só para Investment)
  final investmentCategory = IsarLink<InvestmentCategory>();

  // Automação (Veio de notificação?)
  bool isAutoImported = false;

  // Cartão usado (opcional, só para Expense)
  final card = IsarLink<CreditCard>();

  // É uma assinatura? (só para Expense)
  bool isSubscription = false;

  // Link para assinatura (opcional, só para Expense)
  final subscription = IsarLink<Subscription>();
}

@collection
class BudgetLineItem {
  Id id = Isar.autoIncrement;

  late String name; // "Salário", "Aluguel"
  late double amount;

  @enumerated
  TransactionType type = TransactionType.Expense; // Income or Expense

  @enumerated
  ExpenseType expenseType = ExpenseType.Necessary; // Useful if expense

  bool isPaidThisMonth = false;
  int dueDay = 1; // Dia de vencimento/recebimento
}

enum TransactionType { Income, Expense, Investment }

// ==========================================
// 💳 CARTÕES DE CRÉDITO/DÉBITO
// ==========================================
@collection
class CreditCard {
  Id id = Isar.autoIncrement;
  late String name; // "Nubank", "Inter"
  @enumerated
  CardType type = CardType.Credit;
  bool isActive = true;

  @Backlink(to: 'card')
  final transactions = IsarLinks<GemTransaction>();

  @Backlink(to: 'card')
  final subscriptions = IsarLinks<Subscription>();
}

enum CardType { Credit, Debit, Both }

// ==========================================
// 📱 ASSINATURAS
// ==========================================
@collection
class Subscription {
  Id id = Isar.autoIncrement;
  late String name; // "Netflix"
  late double amount;
  late int billingDay; // 1-31
  final category = IsarLink<BudgetCategory>();
  final card = IsarLink<CreditCard>(); // Opcional
  bool isActive = true;

  @Backlink(to: 'subscription')
  final transactions = IsarLinks<GemTransaction>();
}

// ==========================================
// 🤖 AUTOMAÇÃO (Regras do Leitor de Notif.)
// ==========================================
@collection
class AutoTagRule {
  Id id = Isar.autoIncrement;
  late String keyword; // Ex: "Uber"

  final targetCategory = IsarLink<BudgetCategory>();
}

// ==========================================
// 📖 GRIMOIRE (Diário / Anotações)
// ==========================================
@collection
class GrimoireEntry {
  Id id = Isar.autoIncrement;

  late String title;
  String? content; // O texto da nota
  String? audioPath; // Gravação de voz
  late DateTime date;
}

// ==========================================
// 🏆 REWARD (Loja de Recompensas)
// ==========================================
@collection
class Reward {
  Id id = Isar.autoIncrement;

  late String title; // "Jogar Videogame 1h"
  late int cost; // Preço em coins
  String? icon; // Emoji "🍕" ou "🎮"

  // Se for false, o item é infinito (ex: "1 ep de série").
  // Se for true, some depois de comprar (ex: "Ingresso Show").
  bool isOneTime = false;

  bool isLootBox = false;
}

// ==========================================
// 📅 HISTÓRICO DE ORÇAMENTO (Fechamentos)
// ==========================================
@collection
class MonthlyBudgetHistory {
  Id id = Isar.autoIncrement;

  late int month; // 1 = Janeiro
  late int year; // 2026

  late double totalIncome;
  late double totalExpenses;
  late double balance; // Income - Expenses

  bool wasAutoClosed = false; // Se foi fechado com penalidade por atraso
  late DateTime closedAt;
}
