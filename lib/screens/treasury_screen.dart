import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../providers/financial_provider.dart';
import '../widgets/add_transaction_dialog.dart';
import 'shop_screen.dart';
import 'add_budget_dialog.dart';
import 'cards_management_screen.dart';
import 'subscriptions_management_screen.dart';
import 'income_categories_screen.dart';
import 'investment_categories_screen.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/game_master_service.dart';
import '../providers/isar_provider.dart';

class TreasuryScreen extends ConsumerStatefulWidget {
  const TreasuryScreen({super.key});

  @override
  ConsumerState<TreasuryScreen> createState() => _TreasuryScreenState();
}

class _TreasuryScreenState extends ConsumerState<TreasuryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Observa o Cérebro Financeiro
    final diagnosisAsync = ref.watch(financialDiagnosisProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text('Tesouraria'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.store, color: Colors.amber),
            tooltip: "Mercador",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ShopScreen()),
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.amber,
          labelColor: Colors.amber,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(text: "Visão Geral", icon: Icon(Icons.dashboard, size: 18)),
            Tab(text: "Categorias", icon: Icon(Icons.category, size: 18)),
            Tab(text: "Relatórios", icon: Icon(Icons.bar_chart, size: 18)),
            Tab(text: "Histórico", icon: Icon(Icons.history, size: 18)),
          ],
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabController,
          children: [
            // ABA 1: VISÃO GERAL (Conteúdo atual)
            diagnosisAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, s) => Center(child: Text("Erro: $e")),
              data: (diagnosis) => _buildOverviewTab(context, ref, diagnosis),
            ),
            // ABA 2: CATEGORIAS
            _buildCategoriesTab(context, ref),
            // ABA 3: RELATÓRIOS
            _buildReportsTab(context, ref),
            // ABA 4: HISTÓRICO
            _buildHistoryTab(context, ref),
          ],
        ),
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton.extended(
              onPressed: () =>
                  _openTransactionDialog(context, TransactionType.Expense),
              backgroundColor: Colors.amber,
              label: const Text(
                "Novo Registro",
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
              icon: const Icon(Icons.add, color: Colors.black),
            )
          : null,
    );
  }

  Widget _buildOverviewTab(
    BuildContext context,
    WidgetRef ref,
    FinancialDiagnosis diagnosis,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. CABEÇALHO DE DIAGNÓSTICO
          _DiagnosticCard(diagnosis: diagnosis),

          const SizedBox(height: 16),

          // --- FINANCIAL ADVISOR BOTÃO ---
          Center(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.auto_awesome, color: Colors.cyanAccent),
              label: const Text("Consultar o Oráculo Financeiro"),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.cyanAccent.withOpacity(0.5)),
                foregroundColor: Colors.cyanAccent,
              ),
              onPressed: () => _consultAdvisor(context, ref, diagnosis),
            ),
          ),

          const SizedBox(height: 16),

          // 2. QUADRO DE MISSÕES AUTOMÁTICAS (com alertas de orçamento)
          ref
              .watch(budgetAlertsProvider)
              .when(
                data: (alerts) => _AutoMissionsBoard(
                  missions: diagnosis.generateAutoMissions(
                    budgetAlerts: alerts,
                  ),
                ),
                loading: () => const SizedBox.shrink(),
                error: (_, __) => _AutoMissionsBoard(
                  missions: diagnosis.generateAutoMissions(),
                ),
              ),

          const SizedBox(height: 24),

          // 3. AS CATEGORIAS (Visualização estilo Primo Pobre)
          const Text(
            "🧬 MAPA DO DINHEIRO",
            style: TextStyle(
              color: Colors.grey,
              letterSpacing: 1.5,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),

          _CategoryTile(
            title: "Entradas & Renda Extra",
            value: diagnosis.totalIncome,
            color: Colors.greenAccent,
            icon: Icons.arrow_upward,
            onTap: () =>
                _openTransactionDialog(context, TransactionType.Income),
          ),

          _CategoryTile(
            title: "Gastos Essenciais (Sobrevivência)",
            value: diagnosis.totalEssential,
            color: Colors.redAccent,
            icon: Icons.shield,
            details: "Moradia, Mercado, Saúde, Luz...",
            onTap: () => _openTransactionDialog(
              context,
              TransactionType.Expense,
              defaultType: ExpenseType.Necessary,
            ),
          ),

          _CategoryTile(
            title: "Gastos Não Essenciais (Estilo de Vida)",
            value: diagnosis.totalNonEssential,
            color: Colors.orangeAccent,
            icon: Icons.local_activity,
            details: "Uber, iFood, Streaming, Lazer...",
            onTap: () => _openTransactionDialog(
              context,
              TransactionType.Expense,
              defaultType: ExpenseType.Superfluous,
            ),
          ),

          _CategoryTile(
            title: "Investimentos (Obrigatório)",
            value: diagnosis.totalInvested,
            color: Colors.blueAccent,
            icon: Icons.trending_up,
            details: "Aposentadoria, FIIs, Tesouro...",
            onTap: () => _openTransactionDialog(
              context,
              TransactionType.Expense,
              isInvestment: true,
            ),
          ),

          const SizedBox(height: 30),

          // 4. RESERVA DE EMERGÊNCIA
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E2820),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.lock, color: Colors.green),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Meta Reserva de Emergência",
                      style: TextStyle(color: Colors.greenAccent, fontSize: 12),
                    ),
                    Text(
                      NumberFormat.currency(
                        locale: 'pt_BR',
                        symbol: 'R\$',
                      ).format(diagnosis.idealEmergencyFund),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const Text(
                      "(6x seu Custo Essencial)",
                      style: TextStyle(color: Colors.white38, fontSize: 10),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesTab(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(budgetCategoryProvider);
    final spendingAsync = ref.watch(categorySpendingProvider);
    final alertsAsync = ref.watch(budgetAlertsProvider);

    return categoriesAsync.when(
      data: (categories) {
        return spendingAsync.when(
          data: (spendingMap) {
            return alertsAsync.when(
              data: (alerts) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Alertas de orçamento no topo
                      if (alerts.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.orange),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.warning, color: Colors.orange),
                                  SizedBox(width: 8),
                                  Text(
                                    "ALERTAS DE ORÇAMENTO",
                                    style: TextStyle(
                                      color: Colors.orange,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ...alerts.map(
                                (alert) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    "⚠️ ${alert.category.name}: ${alert.percentage.toStringAsFixed(0)}% usado (R\$ ${NumberFormat.currency(locale: 'pt_BR', symbol: '').format(alert.currentSpending)} / R\$ ${NumberFormat.currency(locale: 'pt_BR', symbol: '').format(alert.limit)})",
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Botões de ação
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (_) => const AddBudgetDialog(),
                                );
                              },
                              icon: const Icon(Icons.add),
                              label: const Text("Nova Categoria"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.amber,
                                foregroundColor: Colors.black,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Botões de gerenciamento
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const CardsManagementScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.credit_card, size: 18),
                              label: const Text("Cartões"),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.amber.withOpacity(0.5),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const SubscriptionsManagementScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.subscriptions, size: 18),
                              label: const Text("Assinaturas"),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.amber.withOpacity(0.5),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Botões de categorias
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const IncomeCategoriesScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.account_balance_wallet,
                                size: 18,
                              ),
                              label: const Text("Receitas"),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.green.withOpacity(0.5),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const InvestmentCategoriesScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.trending_up, size: 18),
                              label: const Text("Investimentos"),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.blue.withOpacity(0.5),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Lista de categorias
                      if (categories.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32.0),
                            child: Text(
                              "Nenhuma categoria criada.\nCrie categorias para organizar seus gastos.",
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        )
                      else
                        ...categories.map((category) {
                          final spending = spendingMap[category] ?? 0.0;
                          final percentage = category.budgetLimit > 0
                              ? (spending / category.budgetLimit * 100).clamp(
                                  0.0,
                                  100.0,
                                )
                              : 0.0;
                          final isOverLimit = spending > category.budgetLimit;

                          return _CategoryBudgetCard(
                            category: category,
                            currentSpending: spending,
                            percentage: percentage,
                            isOverLimit: isOverLimit,
                            onTap: () {
                              // Mostrar transações da categoria
                              _showCategoryTransactions(context, ref, category);
                            },
                          );
                        }),
                    ],
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text("Erro: $e")),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text("Erro: $e")),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text("Erro: $e")),
    );
  }

  void _consultAdvisor(
    BuildContext context,
    WidgetRef ref,
    FinancialDiagnosis diagnosis,
  ) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final isar = ref.read(isarProvider);
      final gm = GameMasterService(isar);

      final data = {
        "income": diagnosis.totalIncome,
        "expenses": diagnosis.totalExpenses,
        "essential": diagnosis.totalEssential,
        "non_essential": diagnosis.totalNonEssential,
        "invested": diagnosis.totalInvested,
      };

      final advice = await gm.consultFinancialAdvisor(data);
      if (mounted) Navigator.pop(context); // Close loading

      if (advice.isNotEmpty && mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.auto_awesome, color: Colors.cyanAccent),
                SizedBox(width: 8),
                Text("Conselho do Oráculo"),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "💡 ${advice['tip']}",
                  style: const TextStyle(
                    fontSize: 16,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  "📈 Investimento:",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.blueAccent,
                  ),
                ),
                Text("${advice['investment_suggestion']}"),
                const SizedBox(height: 20),
                const Text(
                  "📜 Missão Sugerida:",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.amber,
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.assignment, color: Colors.amber),
                  title: Text(advice['mission']['title']),
                  subtitle: Text(
                    "XP: ${advice['mission']['xp']} • Rank: ${advice['mission']['rank']}",
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Fechar"),
              ),
              ElevatedButton(
                onPressed: () async {
                  // Adicionar missão
                  final mission = Mission()
                    ..title = advice['mission']['title']
                    ..xpReward = advice['mission']['xp'] is int
                        ? advice['mission']['xp']
                        : 50
                    ..date = DateTime.now()
                    ..rank = MissionRank.values.firstWhere(
                      (e) => e.name == advice['mission']['rank'],
                      orElse: () => MissionRank.C,
                    );

                  await isar.writeTxn(
                    () async => await isar.missions.put(mission),
                  );
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Missão Aceita!")),
                  );
                },
                child: const Text("Aceitar Missão"),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
    }
  }

  Widget _buildReportsTab(BuildContext context, WidgetRef ref) {
    final diagnosisAsync = ref.watch(financialDiagnosisProvider);
    final spendingAsync = ref.watch(categorySpendingProvider);
    final comparisonAsync = ref.watch(monthlyComparisonProvider);
    final patrimonyAsync = ref.watch(patrimonyEvolutionProvider);
    final cardsAsync = ref.watch(creditCardProvider);
    final subscriptionsAsync = ref.watch(subscriptionProvider);
    final transactionsAsync = ref.watch(transactionProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Relatórios Financeiros",
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),

          // Gráfico de Pizza: Gastos por Categoria
          spendingAsync.when(
            data: (spendingMap) {
              if (spendingMap.isEmpty) {
                return const SizedBox.shrink();
              }
              return _buildCategoryPieChart(spendingMap);
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => const SizedBox.shrink(),
          ),

          const SizedBox(height: 24),

          // Gráfico de Pizza: Receitas por Categoria
          ref
              .watch(incomeCategoryProvider)
              .when(
                data: (incomeCategories) {
                  return transactionsAsync.when(
                    data: (transactions) {
                      return FutureBuilder<Map<int, double>>(
                        future: () async {
                          final now = DateTime.now();
                          final startOfMonth = DateTime(now.year, now.month, 1);
                          final monthlyTransactions = transactions.where(
                            (tx) =>
                                tx.type == TransactionType.Income &&
                                tx.date.isAfter(
                                  startOfMonth.subtract(
                                    const Duration(days: 1),
                                  ),
                                ),
                          );

                          final incomeMap = <int, double>{};
                          for (var tx in monthlyTransactions) {
                            await tx.incomeCategory.load();
                            if (tx.incomeCategory.value != null) {
                              final catId = tx.incomeCategory.value!.id;
                              incomeMap[catId] =
                                  (incomeMap[catId] ?? 0.0) + tx.amount;
                            }
                          }
                          return incomeMap;
                        }(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData || snapshot.data!.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return _buildIncomeCategoryPieChart(
                            incomeCategories,
                            snapshot.data!,
                          );
                        },
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),

          const SizedBox(height: 24),

          // Gráfico de Pizza: Investimentos por Categoria
          ref
              .watch(investmentCategoryProvider)
              .when(
                data: (investmentCategories) {
                  return transactionsAsync.when(
                    data: (transactions) {
                      return FutureBuilder<Map<int, double>>(
                        future: () async {
                          final now = DateTime.now();
                          final startOfMonth = DateTime(now.year, now.month, 1);
                          final monthlyTransactions = transactions.where(
                            (tx) =>
                                tx.type == TransactionType.Investment &&
                                tx.date.isAfter(
                                  startOfMonth.subtract(
                                    const Duration(days: 1),
                                  ),
                                ),
                          );

                          final investmentMap = <int, double>{};
                          for (var tx in monthlyTransactions) {
                            await tx.investmentCategory.load();
                            if (tx.investmentCategory.value != null) {
                              final catId = tx.investmentCategory.value!.id;
                              investmentMap[catId] =
                                  (investmentMap[catId] ?? 0.0) + tx.amount;
                            }
                          }
                          return investmentMap;
                        }(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData || snapshot.data!.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return _buildInvestmentCategoryPieChart(
                            investmentCategories,
                            snapshot.data!,
                          );
                        },
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),

          const SizedBox(height: 24),

          // Gráfico de Pizza: Essenciais vs Não Essenciais
          diagnosisAsync.when(
            data: (diagnosis) => _buildEssentialPieChart(diagnosis),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => const SizedBox.shrink(),
          ),

          const SizedBox(height: 24),

          // Gráfico de Pizza: Gastos por Cartão
          cardsAsync.when(
            data: (cards) {
              return transactionsAsync.when(
                data: (transactions) {
                  return FutureBuilder<Map<int, double>>(
                    future: () async {
                      final now = DateTime.now();
                      final startOfMonth = DateTime(now.year, now.month, 1);
                      final monthlyTransactions = transactions.where(
                        (tx) => tx.date.isAfter(
                          startOfMonth.subtract(const Duration(days: 1)),
                        ),
                      );

                      final spendingMap = <int, double>{};
                      for (var tx in monthlyTransactions) {
                        await tx.card.load();
                        if (tx.card.value != null) {
                          final cardId = tx.card.value!.id;
                          spendingMap[cardId] =
                              (spendingMap[cardId] ?? 0.0) + tx.amount;
                        }
                      }
                      return spendingMap;
                    }(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const SizedBox.shrink();
                      }
                      return _buildCardsPieChart(cards, snapshot.data!);
                    },
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),

          const SizedBox(height: 24),

          // Total de Assinaturas Mensais
          subscriptionsAsync.when(
            data: (subscriptions) {
              if (subscriptions.isEmpty) {
                return const SizedBox.shrink();
              }
              return _buildSubscriptionsSummary(subscriptions);
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),

          const SizedBox(height: 24),

          // Próximas Cobranças
          subscriptionsAsync.when(
            data: (subscriptions) {
              final activeSubs = subscriptions
                  .where((s) => s.isActive)
                  .toList();
              if (activeSubs.isEmpty) {
                return const SizedBox.shrink();
              }
              return _buildUpcomingCharges(activeSubs);
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),

          const SizedBox(height: 24),

          // Gráfico de Barras: Comparativo Mensal
          comparisonAsync.when(
            data: (comparison) => _buildMonthlyComparisonChart(comparison),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => const SizedBox.shrink(),
          ),

          const SizedBox(height: 24),

          // Gráfico de Linha: Evolução Patrimonial
          patrimonyAsync.when(
            data: (evolution) {
              if (evolution.isEmpty) {
                return const SizedBox.shrink();
              }
              return _buildPatrimonyEvolutionChart(evolution);
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildIncomeCategoryPieChart(
    List<IncomeCategory> categories,
    Map<int, double> incomeMap,
  ) {
    final validCategories = categories
        .where((cat) => incomeMap.containsKey(cat.id))
        .toList();
    if (validCategories.isEmpty) {
      return const SizedBox.shrink();
    }

    final total = incomeMap.values.fold<double>(0.0, (sum, v) => sum + v);

    return Container(
      height: 300,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Text(
            "Receitas por Categoria",
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: PieChart(
              PieChartData(
                sections: List.generate(validCategories.length, (index) {
                  final category = validCategories[index];
                  final value = incomeMap[category.id] ?? 0.0;
                  final percentage = total > 0 ? (value / total * 100) : 0.0;

                  Color categoryColor;
                  try {
                    categoryColor = Color(
                      int.parse(category.colorHex.replaceFirst('#', '0xFF')),
                    );
                  } catch (e) {
                    categoryColor = Colors.green;
                  }

                  return PieChartSectionData(
                    value: value,
                    title: '${percentage.toStringAsFixed(0)}%',
                    color: categoryColor,
                    radius: 60,
                    titleStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  );
                }),
                sectionsSpace: 2,
                centerSpaceRadius: 40,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: List.generate(validCategories.length, (index) {
              final category = validCategories[index];
              final value = incomeMap[category.id] ?? 0.0;
              final percentage = total > 0 ? (value / total * 100) : 0.0;
              Color categoryColor;
              try {
                categoryColor = Color(
                  int.parse(category.colorHex.replaceFirst('#', '0xFF')),
                );
              } catch (e) {
                categoryColor = Colors.green;
              }

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: categoryColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${category.name} (${percentage.toStringAsFixed(0)}%)',
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildInvestmentCategoryPieChart(
    List<InvestmentCategory> categories,
    Map<int, double> investmentMap,
  ) {
    final validCategories = categories
        .where((cat) => investmentMap.containsKey(cat.id))
        .toList();
    if (validCategories.isEmpty) {
      return const SizedBox.shrink();
    }

    final total = investmentMap.values.fold<double>(0.0, (sum, v) => sum + v);

    return Container(
      height: 300,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Text(
            "Investimentos por Categoria",
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: PieChart(
              PieChartData(
                sections: List.generate(validCategories.length, (index) {
                  final category = validCategories[index];
                  final value = investmentMap[category.id] ?? 0.0;
                  final percentage = total > 0 ? (value / total * 100) : 0.0;

                  Color categoryColor;
                  try {
                    categoryColor = Color(
                      int.parse(category.colorHex.replaceFirst('#', '0xFF')),
                    );
                  } catch (e) {
                    categoryColor = Colors.blue;
                  }

                  return PieChartSectionData(
                    value: value,
                    title: '${percentage.toStringAsFixed(0)}%',
                    color: categoryColor,
                    radius: 60,
                    titleStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  );
                }),
                sectionsSpace: 2,
                centerSpaceRadius: 40,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: List.generate(validCategories.length, (index) {
              final category = validCategories[index];
              final value = investmentMap[category.id] ?? 0.0;
              final percentage = total > 0 ? (value / total * 100) : 0.0;
              Color categoryColor;
              try {
                categoryColor = Color(
                  int.parse(category.colorHex.replaceFirst('#', '0xFF')),
                );
              } catch (e) {
                categoryColor = Colors.blue;
              }

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: categoryColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${category.name} (${percentage.toStringAsFixed(0)}%)',
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryPieChart(Map<BudgetCategory, double> spendingMap) {
    final categories = spendingMap.keys.toList();
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.red,
      Colors.cyan,
      Colors.amber,
      Colors.pink,
    ];

    return Container(
      height: 300,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Text(
            "Gastos por Categoria",
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: PieChart(
              PieChartData(
                sections: List.generate(categories.length, (index) {
                  final category = categories[index];
                  final value = spendingMap[category] ?? 0.0;
                  final total = spendingMap.values.fold<double>(
                    0.0,
                    (sum, v) => sum + v,
                  );
                  final percentage = total > 0 ? (value / total * 100) : 0.0;

                  Color categoryColor;
                  try {
                    categoryColor = Color(
                      int.parse(category.colorHex.replaceFirst('#', '0xFF')),
                    );
                  } catch (e) {
                    categoryColor = colors[index % colors.length];
                  }

                  return PieChartSectionData(
                    value: value,
                    title: '${percentage.toStringAsFixed(0)}%',
                    color: categoryColor,
                    radius: 60,
                    titleStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  );
                }),
                sectionsSpace: 2,
                centerSpaceRadius: 40,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: List.generate(categories.length, (index) {
              final category = categories[index];
              Color categoryColor;
              try {
                categoryColor = Color(
                  int.parse(category.colorHex.replaceFirst('#', '0xFF')),
                );
              } catch (e) {
                categoryColor = colors[index % colors.length];
              }
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: categoryColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    category.name,
                    style: const TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildEssentialPieChart(FinancialDiagnosis diagnosis) {
    final essential = diagnosis.totalEssential;
    final nonEssential = diagnosis.totalNonEssential;
    final total = essential + nonEssential;

    if (total == 0) {
      return const SizedBox.shrink();
    }

    return Container(
      height: 250,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Text(
            "Gastos Essenciais vs Não Essenciais",
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: PieChart(
              PieChartData(
                sections: [
                  PieChartSectionData(
                    value: essential,
                    title: '${(essential / total * 100).toStringAsFixed(0)}%',
                    color: Colors.redAccent,
                    radius: 60,
                    titleStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  PieChartSectionData(
                    value: nonEssential,
                    title:
                        '${(nonEssential / total * 100).toStringAsFixed(0)}%',
                    color: Colors.orangeAccent,
                    radius: 60,
                    titleStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
                sectionsSpace: 2,
                centerSpaceRadius: 40,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    "Essenciais",
                    style: TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                      color: Colors.orangeAccent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    "Não Essenciais",
                    style: TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyComparisonChart(
    ({
      double currentIncome,
      double previousIncome,
      double currentExpenses,
      double previousExpenses,
    })
    comparison,
  ) {
    return Container(
      height: 250,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Text(
            "Comparativo Mensal",
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY:
                    [
                      comparison.currentIncome,
                      comparison.previousIncome,
                      comparison.currentExpenses,
                      comparison.previousExpenses,
                    ].reduce((a, b) => a > b ? a : b) *
                    1.2,
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final labels = [
                          'Receitas\nAtual',
                          'Receitas\nAnterior',
                          'Despesas\nAtual',
                          'Despesas\nAnterior',
                        ];
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            labels[value.toInt()],
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 10,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                gridData: FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barGroups: [
                  BarChartGroupData(
                    x: 0,
                    barRods: [
                      BarChartRodData(
                        toY: comparison.currentIncome,
                        color: Colors.greenAccent,
                        width: 20,
                      ),
                    ],
                  ),
                  BarChartGroupData(
                    x: 1,
                    barRods: [
                      BarChartRodData(
                        toY: comparison.previousIncome,
                        color: Colors.green.withOpacity(0.5),
                        width: 20,
                      ),
                    ],
                  ),
                  BarChartGroupData(
                    x: 2,
                    barRods: [
                      BarChartRodData(
                        toY: comparison.currentExpenses,
                        color: Colors.redAccent,
                        width: 20,
                      ),
                    ],
                  ),
                  BarChartGroupData(
                    x: 3,
                    barRods: [
                      BarChartRodData(
                        toY: comparison.previousExpenses,
                        color: Colors.red.withOpacity(0.5),
                        width: 20,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPatrimonyEvolutionChart(
    List<({int month, int year, double netWorth})> evolution,
  ) {
    final currency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    // Ordenar por data (mais antigo primeiro)
    final sorted = List.from(evolution)
      ..sort((a, b) {
        if (a.year != b.year) return a.year.compareTo(b.year);
        return a.month.compareTo(b.month);
      });

    final spots = sorted.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.netWorth);
    }).toList();

    final maxY =
        sorted.map((e) => e.netWorth).reduce((a, b) => a > b ? a : b) * 1.1;

    return Container(
      height: 250,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Text(
            "Evolução Patrimonial",
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.grey.withOpacity(0.2),
                      strokeWidth: 1,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() >= sorted.length)
                          return const Text('');
                        final item = sorted[value.toInt()];
                        return Text(
                          '${item.month}/${item.year.toString().substring(2)}',
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          currency.format(value),
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border.all(color: Colors.grey.withOpacity(0.3)),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: Colors.amber,
                    barWidth: 3,
                    dotData: FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: Colors.amber.withOpacity(0.1),
                    ),
                  ),
                ],
                minY: 0,
                maxY: maxY,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTab(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(budgetHistoryProvider);

    return historyAsync.when(
      data: (history) {
        if (history.isEmpty) {
          return const Center(
            child: Text(
              "Nenhum mês fechado ainda.",
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: history.length,
          itemBuilder: (context, index) {
            final monthHistory = history[index];
            return _MonthHistoryCard(history: monthHistory);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text("Erro: $e")),
    );
  }

  void _showCategoryTransactions(
    BuildContext context,
    WidgetRef ref,
    BudgetCategory category,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      builder: (context) {
        final transactionsAsync = ref.watch(transactionProvider);
        return transactionsAsync.when(
          data: (allTransactions) {
            return FutureBuilder<List<GemTransaction>>(
              future: () async {
                // Filtrar por categoria no código
                final categoryTransactions = <GemTransaction>[];
                for (var tx in allTransactions) {
                  await tx.category.load();
                  if (tx.category.value?.id == category.id) {
                    categoryTransactions.add(tx);
                  }
                }
                return categoryTransactions;
              }(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return _buildCategoryTransactionsList(
                  context,
                  category,
                  snapshot.data!,
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text("Erro: $e")),
        );
      },
    );
  }

  Widget _buildCategoryTransactionsList(
    BuildContext context,
    BudgetCategory category,
    List<GemTransaction> transactions,
  ) {
    final currency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final total = transactions.fold<double>(0.0, (sum, tx) => sum + tx.amount);

    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            category.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Total: ${currency.format(total)}",
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),
          if (transactions.isEmpty)
            const Text(
              "Nenhuma transação nesta categoria.",
              style: TextStyle(color: Colors.grey),
            )
          else
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: transactions.length,
                itemBuilder: (context, idx) {
                  final tx = transactions[idx];
                  return ListTile(
                    title: Text(
                      tx.title,
                      style: const TextStyle(color: Colors.white),
                    ),
                    subtitle: Text(
                      DateFormat('dd/MM/yyyy').format(tx.date),
                      style: const TextStyle(color: Colors.grey),
                    ),
                    trailing: Text(
                      currency.format(tx.amount),
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  void _openTransactionDialog(
    BuildContext context,
    TransactionType type, {
    ExpenseType? defaultType,
    bool isInvestment = false,
  }) {
    showDialog(
      context: context,
      builder: (_) => AddTransactionDialog(
        type: type,
        defaultExpenseType: defaultType,
        isInvestment: isInvestment,
      ),
    );
  }

  Widget _buildCardsPieChart(
    List<CreditCard> cards,
    Map<int, double> spendingMap,
  ) {
    // Filtra apenas cartões com gastos
    final cardsWithSpending = cards
        .where((card) => spendingMap.containsKey(card.id))
        .toList();

    if (cardsWithSpending.isEmpty) {
      return const SizedBox.shrink();
    }

    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.red,
      Colors.cyan,
    ];

    return Container(
      height: 300,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Text(
            "Gastos por Cartão",
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: PieChart(
              PieChartData(
                sections: List.generate(cardsWithSpending.length, (index) {
                  final card = cardsWithSpending[index];
                  final value = spendingMap[card.id] ?? 0.0;
                  final total = spendingMap.values.fold<double>(
                    0.0,
                    (sum, v) => sum + v,
                  );
                  final percentage = total > 0 ? (value / total * 100) : 0.0;
                  final color = colors[index % colors.length];

                  return PieChartSectionData(
                    value: value,
                    title: '${percentage.toStringAsFixed(0)}%',
                    color: color,
                    radius: 60,
                    titleStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  );
                }),
                sectionsSpace: 2,
                centerSpaceRadius: 40,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: cardsWithSpending.asMap().entries.map((entry) {
              final index = entry.key;
              final card = entry.value;
              final color = colors[index % colors.length];
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    card.name,
                    style: const TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSubscriptionsSummary(List<Subscription> subscriptions) {
    final activeSubs = subscriptions.where((s) => s.isActive).toList();
    if (activeSubs.isEmpty) {
      return const SizedBox.shrink();
    }

    final total = activeSubs.fold<double>(0.0, (sum, sub) => sum + sub.amount);

    final currency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Total de Assinaturas Mensais",
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            currency.format(total),
            style: const TextStyle(
              color: Colors.amber,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "${activeSubs.length} assinatura(s) ativa(s)",
            style: const TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingCharges(List<Subscription> subscriptions) {
    final now = DateTime.now();
    final currentDay = now.day;

    // Ordena por dia de cobrança
    final sorted = List<Subscription>.from(subscriptions)
      ..sort((a, b) {
        // Próximas cobranças primeiro
        final aNext = a.billingDay >= currentDay
            ? a.billingDay
            : a.billingDay + 31;
        final bNext = b.billingDay >= currentDay
            ? b.billingDay
            : b.billingDay + 31;
        return aNext.compareTo(bNext);
      });

    final currency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Próximas Cobranças",
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ...sorted.take(5).map((sub) {
            final nextDay = sub.billingDay >= currentDay
                ? sub.billingDay
                : sub.billingDay + 31;
            final nextDate = DateTime(now.year, now.month, nextDay);

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sub.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          DateFormat('dd/MM/yyyy').format(nextDate),
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    currency.format(sub.amount),
                    style: const TextStyle(
                      color: Colors.amber,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// --- WIDGETS AUXILIARES ---

class _DiagnosticCard extends StatelessWidget {
  final FinancialDiagnosis diagnosis;

  const _DiagnosticCard({required this.diagnosis});

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    String statusText;
    IconData statusIcon;

    switch (diagnosis.status) {
      case FinancialStatus.campones:
        statusColor = Colors.red;
        statusText = "CAMPONÊS";
        statusIcon = Icons.warning_amber_rounded;
        break;
      case FinancialStatus.mercador:
        statusColor = Colors.orange;
        statusText = "MERCADOR";
        statusIcon = Icons.balance;
        break;
      case FinancialStatus.nobre:
        statusColor = Colors.lightGreen;
        statusText = "NOBRE";
        statusIcon = Icons.check_circle;
        break;
      case FinancialStatus.soberano:
        statusColor = Colors.amber;
        statusText = "SOBERANO";
        statusIcon = Icons.diamond;
        break;
    }

    final currency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [statusColor.withOpacity(0.2), Colors.transparent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(statusIcon, color: statusColor),
              const SizedBox(width: 8),
              Text(
                statusText,
                style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            currency.format(diagnosis.balance),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Text(
            "Saldo Final do Mês (Projeção)",
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _AutoMissionsBoard extends StatelessWidget {
  final List<String> missions;

  const _AutoMissionsBoard({required this.missions});

  @override
  Widget build(BuildContext context) {
    if (missions.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.withOpacity(0.2)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome, color: Colors.amber, size: 16),
              SizedBox(width: 8),
              Text(
                "MISSÕES AUTOMÁTICAS",
                style: TextStyle(
                  color: Colors.amber,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const Divider(color: Colors.white10),
          ...missions.map(
            (m) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("• ", style: TextStyle(color: Colors.white54)),
                  Expanded(
                    child: Text(
                      m,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- WIDGETS AUXILIARES ---

class _CategoryTile extends StatelessWidget {
  final String title;
  final double value;
  final Color color;
  final IconData icon;
  final String? details;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
    this.details,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (details != null)
                        Text(
                          details!,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.4),
                            fontSize: 10,
                          ),
                        ),
                    ],
                  ),
                ),
                Text(
                  currency.format(value),
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Widget para card de categoria com orçamento
class _CategoryBudgetCard extends StatelessWidget {
  final BudgetCategory category;
  final double currentSpending;
  final double percentage;
  final bool isOverLimit;
  final VoidCallback onTap;

  const _CategoryBudgetCard({
    required this.category,
    required this.currentSpending,
    required this.percentage,
    required this.isOverLimit,
    required this.onTap,
  });

  Color _getCategoryColor() {
    try {
      return Color(int.parse(category.colorHex.replaceFirst('#', '0xFF')));
    } catch (e) {
      return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getCategoryColor();
    final currency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.category, color: color, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            "${currency.format(currentSpending)} / ${currency.format(category.budgetLimit)}",
                            style: TextStyle(
                              color: isOverLimit
                                  ? Colors.redAccent
                                  : Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isOverLimit)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red),
                        ),
                        child: const Text(
                          "LIMITE EXCEDIDO",
                          style: TextStyle(
                            color: Colors.redAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    else if (percentage >= 80)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.orange),
                        ),
                        child: const Text(
                          "ATENÇÃO",
                          style: TextStyle(
                            color: Colors.orange,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                LinearPercentIndicator(
                  lineHeight: 8.0,
                  percent: (percentage / 100).clamp(0.0, 1.0),
                  backgroundColor: Colors.grey.withOpacity(0.2),
                  progressColor: isOverLimit
                      ? Colors.redAccent
                      : percentage >= 80
                      ? Colors.orange
                      : color,
                  barRadius: const Radius.circular(4),
                ),
                const SizedBox(height: 4),
                Text(
                  "${percentage.toStringAsFixed(1)}% usado",
                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Widget para card de histórico mensal
class _MonthHistoryCard extends StatelessWidget {
  final MonthlyBudgetHistory history;

  const _MonthHistoryCard({required this.history});

  String _getMonthName(int month) {
    const months = [
      'Janeiro',
      'Fevereiro',
      'Março',
      'Abril',
      'Maio',
      'Junho',
      'Julho',
      'Agosto',
      'Setembro',
      'Outubro',
      'Novembro',
      'Dezembro',
    ];
    return months[month - 1];
  }

  Color _getStatusColor(double balance) {
    if (balance < 0) return Colors.red;
    if (balance == 0) return Colors.orange;
    return Colors.green;
  }

  String _getStatusText(double balance) {
    if (balance < 0) return "LASCADO";
    if (balance == 0) return "EMPATADO";
    return "ORGANIZADO";
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final statusColor = _getStatusColor(history.balance);
    final statusText = _getStatusText(history.balance);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "${_getMonthName(history.month)} ${history.year}",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: statusColor),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Receitas",
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  Text(
                    currency.format(history.totalIncome),
                    style: const TextStyle(
                      color: Colors.greenAccent,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Despesas",
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  Text(
                    currency.format(history.totalExpenses),
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    "Saldo",
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  Text(
                    currency.format(history.balance),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (history.wasAutoClosed)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.grey, size: 14),
                  const SizedBox(width: 4),
                  const Text(
                    "Fechamento automático",
                    style: TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
