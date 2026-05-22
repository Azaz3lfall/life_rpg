import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'isar_provider.dart';
import '../models/models.dart';
import 'player_provider.dart';

// ==========================================
// TRANSACTIONS
// ==========================================

class TransactionNotifier extends StateNotifier<AsyncValue<void>> {
  final Isar isar;
  final PlayerNotifier playerNotifier;

  TransactionNotifier(this.isar, this.playerNotifier)
    : super(const AsyncData(null));

  Future<void> addTransaction({
    required String title,
    required double amount,
    required TransactionType type,
    BudgetCategory? category,
    IncomeCategory? incomeCategory,
    InvestmentCategory? investmentCategory,
    ExpenseType expenseType = ExpenseType.Necessary,
    bool isFixedCost = false,
    CreditCard? card,
    bool isSubscription = false,
    Subscription? subscription,
    DateTime? date,
  }) async {
    final newTx = GemTransaction()
      ..title = title
      ..amount = amount
      ..type = type
      ..date = date ?? DateTime.now()
      ..expenseType = expenseType
      ..isFixedCost = isFixedCost
      ..isSubscription = isSubscription;

    if (category != null) {
      newTx.category.value = category;
    }
    if (incomeCategory != null) {
      newTx.incomeCategory.value = incomeCategory;
    }
    if (investmentCategory != null) {
      newTx.investmentCategory.value = investmentCategory;
    }
    if (card != null) {
      newTx.card.value = card;
    }
    if (subscription != null) {
      newTx.subscription.value = subscription;
    }

    await isar.writeTxn(() async {
      await isar.gemTransactions.put(newTx);
      if (category != null) {
        await newTx.category.save();
      }
      if (incomeCategory != null) {
        await newTx.incomeCategory.save();
      }
      if (investmentCategory != null) {
        await newTx.investmentCategory.save();
      }
      if (card != null) {
        await newTx.card.save();
      }
      if (subscription != null) {
        await newTx.subscription.save();
      }

      // Update Player Wealth
      final player = await isar.players.where().findFirst();
      if (player != null) {
        if (type == TransactionType.Income ||
            type == TransactionType.Investment) {
          player.totalNetWorth += amount;
          if (type == TransactionType.Investment) {
            playerNotifier.addXP(
              amount * 0.05,
            ); // Menos XP por investimento direto
          }
        } else if (type == TransactionType.Expense) {
          player.totalNetWorth -= amount;

          // XP RULES
          if (isFixedCost) {
            // Conta Fixa Paga = +15 XP (Responsabilidade)
            playerNotifier.addXP(15);
          } else {
            if (expenseType == ExpenseType.Superfluous) {
              if (player.superfluousSpendPermission) {
                // Tem permissão? Ok.
                // Opcional: Consumir permissão ou só checar. Assumindo permanente por enquanto.
              } else {
                // PENALIDADE: Gasto Supérfluo sem permissão = Perde XP
                // Como não tenho subtractXP publico, uso addXP negativo?
                // O PlayerNotifier.addXP soma. Se passar negativo, ele subtrai.
                // Mas verifique se ele suporta. O código original era: player.currentXP += amount.
                // Vamos assumir que suporta.
                playerNotifier.addXP(-20);
              }
            }
          }
        }
        await isar.players.put(player);
      }
    });
  }

  Future<void> updateWealth(double newAmount) async {
    final player = await isar.players.where().findFirst();
    if (player != null) {
      await isar.writeTxn(() async {
        player.totalNetWorth = newAmount;
        await isar.players.put(player);
      });
    }
  }

  Future<void> updateBudget({
    double? income,
    double? expenses,
    double? savingsRate,
  }) async {
    final player = await isar.players.where().findFirst();
    if (player != null) {
      await isar.writeTxn(() async {
        if (income != null) player.fixedMonthlyIncome = income;
        if (expenses != null) player.fixedMonthlyExpenses = expenses;
        if (savingsRate != null) player.targetSavingsRate = savingsRate;
        await isar.players.put(player);
      });
    }
  }

  // Helper: Returns [month, year] if a month is available to close.
  // Returns null if outside window, already closed, or no data (new user).
  Future<List<int>?> getCloseableMonth() async {
    final now = DateTime.now();
    int targetMonth;
    int targetYear;

    if (now.day >= 27) {
      targetMonth = now.month;
      targetYear = now.year;
    } else if (now.day <= 10) {
      final prev = DateTime(now.year, now.month - 1, 1);
      targetMonth = prev.month;
      targetYear = prev.year;
    } else {
      return null; // Outside window
    }

    // 1. Check if ALREADY CLOSED
    final isClosed =
        await isar.monthlyBudgetHistorys
            .filter()
            .monthEqualTo(targetMonth)
            .yearEqualTo(targetYear)
            .findFirst() !=
        null;

    if (isClosed) return null;

    // 2. Check if HAS DATA (Prevent New User from closing empty previous month)
    final start = DateTime(targetYear, targetMonth, 1);
    final end = DateTime(targetYear, targetMonth + 1, 0, 23, 59, 59);

    final txCount = await isar.gemTransactions
        .filter()
        .dateBetween(start, end)
        .count();

    // Also check budget items? No, they become transactions when processed.
    // If user processed nothing, balance is 0.
    // However, we might want to allow closing 0 balance if user explicitly wants?
    // User said: "como estou começando agora não tem sentido ter mes anterior"
    // So if txCount == 0, we assume it's a "ghost month" -> return null.
    if (txCount == 0) return null;

    return [targetMonth, targetYear];
  }

  Future<void> checkAutoClose() async {
    final now = DateTime.now();

    // Logic: If today > 10th, and last month wasn't closed, close it with penalty.
    final prevMonthDate = DateTime(
      now.year,
      now.month - 1,
      15,
    ); // Middle of prev month

    final alreadyClosed = await isar.monthlyBudgetHistorys
        .filter()
        .monthEqualTo(prevMonthDate.month)
        .yearEqualTo(prevMonthDate.year)
        .findFirst();

    // Check if it HAD data logic?
    // If I created account today (Jan 3), Dec had no data.
    // If I checkAutoClose on Jan 11, it will see Dec not closed.
    // Should I auto-close Dec? No.
    // So we apply the same "Has Data" check.

    if (alreadyClosed == null && now.day > 10) {
      final start = DateTime(prevMonthDate.year, prevMonthDate.month, 1);
      final end = DateTime(prevMonthDate.year, prevMonthDate.month + 1, 0);
      final txCount = await isar.gemTransactions
          .filter()
          .dateBetween(start, end)
          .count();

      if (txCount > 0) {
        // Only penalize if there was actual activity to close
        await _performClose(
          prevMonthDate.month,
          prevMonthDate.year,
          isAuto: true,
        );
      }
    }
  }

  Future<void> closeMonth(int month, int year) async {
    // We trust the UI calls this with valid params from getCloseableMonth
    // But for safety:
    final isClosed =
        await isar.monthlyBudgetHistorys
            .filter()
            .monthEqualTo(month)
            .yearEqualTo(year)
            .findFirst() !=
        null;
    if (isClosed) return; // Silent return or error

    await _performClose(month, year, isAuto: false);
  }

  Future<void> _performClose(
    int month,
    int year, {
    required bool isAuto,
  }) async {
    // 1. Calculate Finances for that Month
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 0, 23, 59, 59);

    final txs = await isar.gemTransactions
        .filter()
        .dateBetween(start, end)
        .findAll();

    double income = 0;
    double expense = 0;
    double invested = 0;

    for (var tx in txs) {
      if (tx.type == TransactionType.Income) {
        income += tx.amount;
      } else if (tx.type == TransactionType.Investment) {
        invested += tx.amount;
      } else if (tx.type == TransactionType.Expense) {
        expense += tx.amount;
      }
    }

    // Investment counts as "Expense" for cash flow (money leaving wallet),
    // but we track it separately for net worth.
    // However, traditionally balance = Income - Outflows.
    // Let's assume balance = Income - (Expenses + Investments).
    final balance = income - (expense + invested);

    // 2. Save History
    final history = MonthlyBudgetHistory()
      ..month = month
      ..year = year
      ..totalIncome = income
      ..totalExpenses = expense + invested
      ..balance = balance
      ..closedAt = DateTime.now()
      ..wasAutoClosed = isAuto;

    await isar.writeTxn(() async {
      await isar.monthlyBudgetHistorys.put(history);

      // 3. XP Logic (Updated for RPG System)
      if (isAuto) {
        playerNotifier.addXP(-50); // Penalty
      } else {
        // Recompensas baseadas no Rank Financeiro
        if (balance < 0) {
          playerNotifier.addXP(-20); // LASCADO
        } else if (invested > 0 && balance >= 0) {
          playerNotifier.addXP(
            100 + (invested * 0.1),
          ); // ORGANIZADO/PROSPERO (Bônus por investir)
        } else {
          playerNotifier.addXP(50); // EMPATADO (Pelo menos não deve nada)
        }
      }
    });
  }
}

// ==========================================
// CÉREBRO PRIMO POBRE (DIAGNÓSTICO)
// ==========================================

enum FinancialStatus {
  campones, // Sobrevivência / Início / Balanço negativo ou muito baixo
  mercador, // Fluxo de Caixa Positivo / Acumulando / Investe pouco
  nobre, // Patrimônio Consolidado / Investe regularmente
  soberano, // Liberdade Financeira / Investe pesado (acima de 20%)
}

class FinancialDiagnosis {
  final double totalIncome;
  final double totalEssential;
  final double totalNonEssential;
  final double totalInvested;

  FinancialDiagnosis({
    required this.totalIncome,
    required this.totalEssential,
    required this.totalNonEssential,
    required this.totalInvested,
  });

  double get totalExpenses => totalEssential + totalNonEssential;
  double get balance => totalIncome - totalExpenses - totalInvested;

  // Regra do Duda: Reserva de Emergência = 6x Custo Essencial
  double get idealEmergencyFund => totalEssential * 6;

  // Define o Status do Player (4 classes: Camponês, Mercador, Nobre, Soberano)
  FinancialStatus get status {
    // Se o balanço é negativo ou muito baixo (< 10% da renda), é Camponês
    if (balance < 0 || (balance < (totalIncome * 0.1) && totalInvested == 0)) {
      return FinancialStatus.campones;
    }
    // Se investe mais de 20% da renda, é Soberano
    if (totalInvested > 0 && totalInvested >= (totalIncome * 0.2)) {
      return FinancialStatus.soberano;
    }
    // Se investe regularmente (entre 5% e 20%), é Nobre
    if (totalInvested > 0 && totalInvested >= (totalIncome * 0.05)) {
      return FinancialStatus.nobre;
    }
    // Se investe pouco ou não investe mas tem saldo positivo, é Mercador
    if (balance >= 0) {
      return FinancialStatus.mercador;
    }
    // Fallback: Camponês
    return FinancialStatus.campones;
  }

  String get statusTitle {
    switch (status) {
      case FinancialStatus.campones:
        return "Camponês";
      case FinancialStatus.mercador:
        return "Mercador";
      case FinancialStatus.nobre:
        return "Nobre";
      case FinancialStatus.soberano:
        return "Soberano";
    }
  }

  // Gera as Missões baseadas nos dados reais do Isar
  // Agora também inclui alertas de orçamento
  List<String> generateAutoMissions({List<BudgetAlert>? budgetAlerts}) {
    final missions = <String>[];

    // Missões baseadas em alertas de orçamento
    if (budgetAlerts != null && budgetAlerts.isNotEmpty) {
      for (var alert in budgetAlerts) {
        if (alert.percentage >= 100) {
          missions.add(
            "🚨 LIMITE EXCEDIDO: A categoria '${alert.category.name}' ultrapassou o limite de R\$ ${alert.limit.toStringAsFixed(2)}. Gasto atual: R\$ ${alert.currentSpending.toStringAsFixed(2)}.",
          );
        } else if (alert.percentage >= 90) {
          missions.add(
            "⚠️ ALERTA CRÍTICO: A categoria '${alert.category.name}' está em ${alert.percentage.toStringAsFixed(0)}% do limite (R\$ ${alert.currentSpending.toStringAsFixed(2)} / R\$ ${alert.limit.toStringAsFixed(2)}). Reduza gastos urgentemente!",
          );
        } else {
          missions.add(
            "📊 ATENÇÃO: A categoria '${alert.category.name}' está em ${alert.percentage.toStringAsFixed(0)}% do limite. Monitore seus gastos.",
          );
        }
      }
    }

    if (status == FinancialStatus.campones) {
      if (balance < 0) {
        missions.add(
          "🛑 ESTANCAR SANGRAMENTO: Cortar R\$ ${balance.abs().toStringAsFixed(2)} de gastos Supérfluos.",
        );
        missions.add("⚔️ CAÇADA: Fazer Renda Extra urgente.");
      } else {
        missions.add("🛡️ DEFESA: Começar a Reserva de Emergência.");
      }
      if (totalNonEssential > totalEssential) {
        missions.add(
          "⚖️ EQUILÍBRIO: Seus gastos supérfluos estão maiores que os essenciais. Corte!",
        );
      }
    }

    if (status == FinancialStatus.mercador) {
      if (totalInvested == 0) {
        missions.add(
          "🌱 SEMENTE: Realizar o primeiro investimento (qualquer valor).",
        );
      } else {
        missions.add("🚀 SCALING: Aumentar aportes em 5% no próximo mês.");
      }
    }

    if (status == FinancialStatus.nobre || status == FinancialStatus.soberano) {
      missions.add("💰 EXPANSÃO: Diversificar investimentos ou aumentar patrimônio.");
    }

    return missions;
  }
}

// 2. O Provider que calcula tudo automaticamente
final financialDiagnosisProvider = Provider<AsyncValue<FinancialDiagnosis>>((
  ref,
) {
  // Escuta as transações do mês atual que já vêm do seu código existente
  final transactionsAsync = ref.watch(transactionProvider);

  return transactionsAsync.whenData((transactions) {
    double income = 0;
    double essential = 0;
    double nonEssential = 0;
    double invested = 0;

    for (var tx in transactions) {
      if (tx.type == TransactionType.Income) {
        income += tx.amount;
      } else if (tx.type == TransactionType.Investment) {
        invested += tx.amount;
      } else if (tx.type == TransactionType.Expense) {
        // Usa sua lógica de ExpenseType
        if (tx.expenseType == ExpenseType.Necessary) {
          essential += tx.amount;
        } else {
          nonEssential += tx.amount; // Superfluous
        }
      }
    }

    return FinancialDiagnosis(
      totalIncome: income,
      totalEssential: essential,
      totalNonEssential: nonEssential,
      totalInvested: invested,
    );
  });
});

// History Provider
final budgetHistoryProvider = StreamProvider<List<MonthlyBudgetHistory>>((
  ref,
) async* {
  final isar = ref.watch(isarProvider);
  yield* isar.monthlyBudgetHistorys
      .where()
      .sortByYearDesc()
      .thenByMonthDesc()
      .findAll()
      .asStream();
});

// Update Transaction Provider to only return CURRENT MONTH transactions
final transactionProvider = StreamProvider<List<GemTransaction>>((ref) async* {
  final isar = ref.watch(isarProvider);
  final now = DateTime.now();
  final startOfMonth = DateTime(now.year, now.month, 1);

  yield* isar.gemTransactions
      .filter()
      .dateGreaterThan(startOfMonth)
      .sortByDateDesc()
      .findAll()
      .asStream();

  yield* isar.gemTransactions
      .filter()
      .dateGreaterThan(startOfMonth)
      .sortByDateDesc()
      .watch(fireImmediately: true);
});

final transactionControllerProvider =
    StateNotifierProvider<TransactionNotifier, AsyncValue<void>>((ref) {
      final isar = ref.watch(isarProvider);
      final playerNotifier = ref.watch(playerControllerProvider.notifier);
      return TransactionNotifier(isar, playerNotifier);
    });

// ==========================================
// GOALS
// ==========================================

final goalProvider = StreamProvider<List<Goal>>((ref) async* {
  final isar = ref.watch(isarProvider);
  yield* isar.goals.where().findAll().asStream();
  yield* isar.goals.where().watch(fireImmediately: true);
});

class GoalNotifier extends StateNotifier<AsyncValue<void>> {
  final Isar isar;

  GoalNotifier(this.isar) : super(const AsyncData(null));

  Future<void> addGoal(String title, double targetValue, String unit) async {
    final newGoal = Goal()
      ..title = title
      ..targetValue = targetValue
      ..currentValue = 0
      ..unit = unit
      ..isCompleted = false;

    await isar.writeTxn(() async {
      await isar.goals.put(newGoal);
    });
  }

  Future<void> updateProgress(Goal goal, double current) async {
    await isar.writeTxn(() async {
      goal.currentValue = current;
      goal.isCompleted = goal.currentValue >= goal.targetValue;
      await isar.goals.put(goal);
    });
  }

  Future<void> deleteGoal(Goal goal) async {
    await isar.writeTxn(() async {
      await isar.goals.delete(goal.id);
    });
  }
}

final goalControllerProvider =
    StateNotifierProvider<GoalNotifier, AsyncValue<void>>((ref) {
      final isar = ref.watch(isarProvider);
      return GoalNotifier(isar);
    });

// ==========================================
// BUDGET CATEGORIES
// ==========================================

final budgetCategoryProvider = StreamProvider<List<BudgetCategory>>((
  ref,
) async* {
  final isar = ref.watch(isarProvider);
  yield* isar.budgetCategorys.where().findAll().asStream();
  yield* isar.budgetCategorys.where().watch(fireImmediately: true);
});

class BudgetCategoryNotifier extends StateNotifier<AsyncValue<void>> {
  final Isar isar;

  BudgetCategoryNotifier(this.isar) : super(const AsyncData(null));

  Future<void> addCategory({
    required String name,
    required double budgetLimit,
    required String colorHex,
    required String iconName,
  }) async {
    final newCat = BudgetCategory()
      ..name = name
      ..budgetLimit = budgetLimit
      ..colorHex = colorHex
      ..iconName = iconName;

    await isar.writeTxn(() async {
      await isar.budgetCategorys.put(newCat);
    });
  }

  Future<void> deleteCategory(int id) async {
    await isar.writeTxn(() async {
      await isar.budgetCategorys.delete(id);
    });
  }
}

final budgetCategoryControllerProvider =
    StateNotifierProvider<BudgetCategoryNotifier, AsyncValue<void>>((ref) {
      final isar = ref.watch(isarProvider);
      return BudgetCategoryNotifier(isar);
    });

// ==========================================
// AUTO TAG RULES
// ==========================================

final autoTagRuleProvider = StreamProvider<List<AutoTagRule>>((ref) async* {
  final isar = ref.watch(isarProvider);
  yield* isar.autoTagRules.where().findAll().asStream();
  yield* isar.autoTagRules.where().watch(fireImmediately: true);
});

class AutoTagRuleNotifier extends StateNotifier<AsyncValue<void>> {
  final Isar isar;

  AutoTagRuleNotifier(this.isar) : super(const AsyncData(null));

  // FIX: Accept BudgetCategory object, not String
  Future<void> addRule(String keyword, BudgetCategory targetCat) async {
    final newRule = AutoTagRule()..keyword = keyword;

    newRule.targetCategory.value = targetCat;

    await isar.writeTxn(() async {
      await isar.autoTagRules.put(newRule);
      await newRule.targetCategory.save();
    });
  }

  Future<void> deleteRule(int id) async {
    await isar.writeTxn(() async {
      await isar.autoTagRules.delete(id);
    });
  }
}

final autoTagRuleControllerProvider =
    StateNotifierProvider<AutoTagRuleNotifier, AsyncValue<void>>((ref) {
      final isar = ref.watch(isarProvider);
      return AutoTagRuleNotifier(isar);
    });

// ==========================================
// BUDGET LINE ITEMS (Orçamento Detalhado)
// ==========================================

final budgetLineItemProvider = StreamProvider<List<BudgetLineItem>>((
  ref,
) async* {
  final isar = ref.watch(isarProvider);
  yield* isar.budgetLineItems.where().findAll().asStream();
  yield* isar.budgetLineItems.where().watch(fireImmediately: true);
});

class BudgetLineItemNotifier extends StateNotifier<AsyncValue<void>> {
  final Isar isar;
  final TransactionNotifier transactionNotifier;

  BudgetLineItemNotifier(this.isar, this.transactionNotifier)
    : super(const AsyncData(null));

  Future<void> addItem({
    required String name,
    required double amount,
    required TransactionType type,
    ExpenseType expenseType = ExpenseType.Necessary,
  }) async {
    final newItem = BudgetLineItem()
      ..name = name
      ..amount = amount
      ..type = type
      ..expenseType =
          expenseType // Defaults to Necessary if type is Income (ignored)
      ..isPaidThisMonth = false;

    await isar.writeTxn(() async {
      await isar.budgetLineItems.put(newItem);
    });
  }

  Future<void> deleteItem(int id) async {
    await isar.writeTxn(() async {
      await isar.budgetLineItems.delete(id);
    });
  }

  Future<void> processItem(BudgetLineItem item) async {
    if (item.isPaidThisMonth) return; // Already processed

    // 1. Create the GemTransaction via existing logic
    await transactionNotifier.addTransaction(
      title: item.name,
      amount: item.amount,
      type: item.type,
      expenseType: item.expenseType,
      isFixedCost: true, // Budget items are inherently fixed/recurring
    );

    // 2. Mark as paid
    await isar.writeTxn(() async {
      item.isPaidThisMonth = true;
      await isar.budgetLineItems.put(item);
    });
  }

  Future<void> resetMonthlyStatus() async {
    // Called when closing month or manually
    final items = await isar.budgetLineItems.where().findAll();
    await isar.writeTxn(() async {
      for (var item in items) {
        item.isPaidThisMonth = false;
        await isar.budgetLineItems.put(item);
      }
    });
  }
}

final budgetLineItemControllerProvider =
    StateNotifierProvider<BudgetLineItemNotifier, AsyncValue<void>>((ref) {
      final isar = ref.watch(isarProvider);
      final txNotifier = ref.watch(transactionControllerProvider.notifier);
      return BudgetLineItemNotifier(isar, txNotifier);
    });

// ==========================================
// CATEGORY SPENDING & BUDGET ALERTS
// ==========================================

// Classe para alertas de orçamento
class BudgetAlert {
  final BudgetCategory category;
  final double currentSpending;
  final double limit;
  final double percentage;

  BudgetAlert({
    required this.category,
    required this.currentSpending,
    required this.limit,
    required this.percentage,
  });
}

// Provider que calcula gastos por categoria no mês atual
final categorySpendingProvider =
    Provider<AsyncValue<Map<BudgetCategory, double>>>((ref) {
  final transactionsAsync = ref.watch(transactionProvider);

  return transactionsAsync.whenData((transactions) {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);

    // Filtra transações do mês atual que são despesas
    final monthlyExpenses = transactions.where((tx) =>
        tx.type == TransactionType.Expense &&
        tx.date.isAfter(startOfMonth.subtract(const Duration(days: 1))));

    // Calcula gastos por categoria
    final spendingMap = <BudgetCategory, double>{};

    for (var tx in monthlyExpenses) {
      if (tx.category.value != null) {
        final category = tx.category.value!;
        spendingMap[category] = (spendingMap[category] ?? 0.0) + tx.amount;
      }
    }

    return spendingMap;
  });
});

// Provider que gera alertas de orçamento
final budgetAlertsProvider = Provider<AsyncValue<List<BudgetAlert>>>((ref) {
  final spendingAsync = ref.watch(categorySpendingProvider);
  final categoriesAsync = ref.watch(budgetCategoryProvider);

  return spendingAsync.when(
    data: (spendingMap) {
      return categoriesAsync.when(
        data: (categories) {
          final alerts = <BudgetAlert>[];

          for (var category in categories) {
            if (category.budgetLimit > 0) {
              final currentSpending = spendingMap[category] ?? 0.0;
              final percentage = (currentSpending / category.budgetLimit) * 100;

              // Alerta se > 80% do limite
              if (percentage >= 80) {
                alerts.add(BudgetAlert(
                  category: category,
                  currentSpending: currentSpending,
                  limit: category.budgetLimit,
                  percentage: percentage,
                ));
              }
            }
          }

          return AsyncValue.data(alerts);
        },
        loading: () => const AsyncValue.loading(),
        error: (e, s) => AsyncValue.error(e, s),
      );
    },
    loading: () => const AsyncValue.loading(),
    error: (e, s) => AsyncValue.error(e, s),
  );
});

// Provider para evolução patrimonial (histórico de totalNetWorth)
final patrimonyEvolutionProvider =
    StreamProvider<List<({int month, int year, double netWorth})>>((ref) async* {
  final isar = ref.watch(isarProvider);
  final player = await isar.players.where().findFirst();

  if (player == null) {
    yield [];
    return;
  }

  // Busca histórico de fechamentos mensais
  final history = await isar.monthlyBudgetHistorys
      .where()
      .sortByYearDesc()
      .thenByMonthDesc()
      .findAll();

  // Converte para formato de evolução
  final evolution = history.map((h) {
    // Calcula netWorth aproximado baseado no histórico
    // (pode ser melhorado com campo específico no MonthlyBudgetHistory)
    return (
      month: h.month,
      year: h.year,
      netWorth: h.balance, // Usa balance como proxy
    );
  }).toList();

  yield evolution;
});

// Provider para comparativo mês atual vs anterior
final monthlyComparisonProvider =
    FutureProvider<({double currentIncome, double previousIncome, double currentExpenses, double previousExpenses})>((ref) async {
  final transactionsAsync = ref.watch(transactionProvider);
  final isar = ref.watch(isarProvider);

  final currentTransactions = transactionsAsync.when(
    data: (txs) => txs,
    loading: () => <GemTransaction>[],
    error: (_, __) => <GemTransaction>[],
  );
  final now = DateTime.now();
  final startOfPreviousMonth = DateTime(now.year, now.month - 1, 1);
  final endOfPreviousMonth = DateTime(now.year, now.month, 0, 23, 59, 59);

  // Calcula mês atual
  double currentIncome = 0;
  double currentExpenses = 0;
  for (var tx in currentTransactions) {
    if (tx.type == TransactionType.Income) {
      currentIncome += tx.amount;
    } else if (tx.type == TransactionType.Expense) {
      currentExpenses += tx.amount;
    }
  }

  // Calcula mês anterior
  final previousTransactions = await isar.gemTransactions
      .filter()
      .dateBetween(startOfPreviousMonth, endOfPreviousMonth)
      .findAll();

  double previousIncome = 0;
  double previousExpenses = 0;
  for (var tx in previousTransactions) {
    if (tx.type == TransactionType.Income) {
      previousIncome += tx.amount;
    } else if (tx.type == TransactionType.Expense) {
      previousExpenses += tx.amount;
    }
  }

  return (
    currentIncome: currentIncome,
    previousIncome: previousIncome,
    currentExpenses: currentExpenses,
    previousExpenses: previousExpenses,
  );
});

// ==========================================
// CREDIT CARDS
// ==========================================

final creditCardProvider = StreamProvider<List<CreditCard>>((ref) async* {
  final isar = ref.watch(isarProvider);
  yield* isar.creditCards.where().findAll().asStream();
  yield* isar.creditCards.where().watch(fireImmediately: true);
});

class CreditCardNotifier extends StateNotifier<AsyncValue<void>> {
  final Isar isar;

  CreditCardNotifier(this.isar) : super(const AsyncData(null));

  Future<void> addCard({
    required String name,
    required CardType type,
  }) async {
    final newCard = CreditCard()
      ..name = name
      ..type = type
      ..isActive = true;

    await isar.writeTxn(() async {
      await isar.creditCards.put(newCard);
    });
  }

  Future<void> updateCard(CreditCard card) async {
    await isar.writeTxn(() async {
      await isar.creditCards.put(card);
    });
  }

  Future<void> deleteCard(int id) async {
    await isar.writeTxn(() async {
      await isar.creditCards.delete(id);
    });
  }

  Future<void> toggleActive(CreditCard card) async {
    await isar.writeTxn(() async {
      card.isActive = !card.isActive;
      await isar.creditCards.put(card);
    });
  }
}

final creditCardControllerProvider =
    StateNotifierProvider<CreditCardNotifier, AsyncValue<void>>((ref) {
      final isar = ref.watch(isarProvider);
      return CreditCardNotifier(isar);
    });

// ==========================================
// SUBSCRIPTIONS
// ==========================================

final subscriptionProvider = StreamProvider<List<Subscription>>((ref) async* {
  final isar = ref.watch(isarProvider);
  yield* isar.subscriptions.where().findAll().asStream();
  yield* isar.subscriptions.where().watch(fireImmediately: true);
});

class SubscriptionNotifier extends StateNotifier<AsyncValue<void>> {
  final Isar isar;

  SubscriptionNotifier(this.isar) : super(const AsyncData(null));

  Future<void> addSubscription({
    required String name,
    required double amount,
    required int billingDay,
    BudgetCategory? category,
    CreditCard? card,
  }) async {
    final newSub = Subscription()
      ..name = name
      ..amount = amount
      ..billingDay = billingDay
      ..isActive = true;

    if (category != null) {
      newSub.category.value = category;
    }
    if (card != null) {
      newSub.card.value = card;
    }

    await isar.writeTxn(() async {
      await isar.subscriptions.put(newSub);
      await newSub.category.save();
      await newSub.card.save();
    });
  }

  Future<void> updateSubscription(Subscription subscription) async {
    await isar.writeTxn(() async {
      await isar.subscriptions.put(subscription);
      await subscription.category.save();
      await subscription.card.save();
    });
  }

  Future<void> deleteSubscription(int id) async {
    await isar.writeTxn(() async {
      await isar.subscriptions.delete(id);
    });
  }

  Future<void> toggleActive(Subscription subscription) async {
    await isar.writeTxn(() async {
      subscription.isActive = !subscription.isActive;
      await isar.subscriptions.put(subscription);
    });
  }
}

final subscriptionControllerProvider =
    StateNotifierProvider<SubscriptionNotifier, AsyncValue<void>>((ref) {
      final isar = ref.watch(isarProvider);
      return SubscriptionNotifier(isar);
    });

// ==========================================
// INCOME CATEGORIES
// ==========================================

final incomeCategoryProvider = StreamProvider<List<IncomeCategory>>((ref) async* {
  final isar = ref.watch(isarProvider);
  yield* isar.incomeCategorys.where().findAll().asStream();
  yield* isar.incomeCategorys.where().watch(fireImmediately: true);
});

class IncomeCategoryNotifier extends StateNotifier<AsyncValue<void>> {
  final Isar isar;

  IncomeCategoryNotifier(this.isar) : super(const AsyncData(null));

  Future<void> addCategory({
    required String name,
    required String colorHex,
    required String iconName,
  }) async {
    final newCat = IncomeCategory()
      ..name = name
      ..colorHex = colorHex
      ..iconName = iconName;

    await isar.writeTxn(() async {
      await isar.incomeCategorys.put(newCat);
    });
  }

  Future<void> updateCategory(IncomeCategory category) async {
    await isar.writeTxn(() async {
      await isar.incomeCategorys.put(category);
    });
  }

  Future<void> deleteCategory(int id) async {
    await isar.writeTxn(() async {
      await isar.incomeCategorys.delete(id);
    });
  }
}

final incomeCategoryControllerProvider =
    StateNotifierProvider<IncomeCategoryNotifier, AsyncValue<void>>((ref) {
      final isar = ref.watch(isarProvider);
      return IncomeCategoryNotifier(isar);
    });

// ==========================================
// INVESTMENT CATEGORIES
// ==========================================

final investmentCategoryProvider = StreamProvider<List<InvestmentCategory>>((ref) async* {
  final isar = ref.watch(isarProvider);
  yield* isar.investmentCategorys.where().findAll().asStream();
  yield* isar.investmentCategorys.where().watch(fireImmediately: true);
});

class InvestmentCategoryNotifier extends StateNotifier<AsyncValue<void>> {
  final Isar isar;

  InvestmentCategoryNotifier(this.isar) : super(const AsyncData(null));

  Future<void> addCategory({
    required String name,
    required String colorHex,
    required String iconName,
  }) async {
    final newCat = InvestmentCategory()
      ..name = name
      ..colorHex = colorHex
      ..iconName = iconName;

    await isar.writeTxn(() async {
      await isar.investmentCategorys.put(newCat);
    });
  }

  Future<void> updateCategory(InvestmentCategory category) async {
    await isar.writeTxn(() async {
      await isar.investmentCategorys.put(category);
    });
  }

  Future<void> deleteCategory(int id) async {
    await isar.writeTxn(() async {
      await isar.investmentCategorys.delete(id);
    });
  }
}

final investmentCategoryControllerProvider =
    StateNotifierProvider<InvestmentCategoryNotifier, AsyncValue<void>>((ref) {
      final isar = ref.watch(isarProvider);
      return InvestmentCategoryNotifier(isar);
    });
