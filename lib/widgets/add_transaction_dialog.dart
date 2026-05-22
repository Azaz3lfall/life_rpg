import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../providers/financial_provider.dart';
import '../providers/player_provider.dart';

class AddTransactionDialog extends ConsumerStatefulWidget {
  final TransactionType type;
  final ExpenseType? defaultExpenseType;
  final bool isInvestment;

  const AddTransactionDialog({
    super.key,
    required this.type,
    this.defaultExpenseType,
    this.isInvestment = false,
  });

  @override
  ConsumerState<AddTransactionDialog> createState() =>
      _AddTransactionDialogState();
}

class _AddTransactionDialogState extends ConsumerState<AddTransactionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();

  late TransactionType _selectedType;
  late ExpenseType _selectedExpenseType;
  bool _isFixedCost = false;
  BudgetCategory? _selectedCategory;
  IncomeCategory? _selectedIncomeCategory;
  InvestmentCategory? _selectedInvestmentCategory;
  CreditCard? _selectedCard;
  bool _isSubscription = false;
  Subscription? _selectedSubscription;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.type;
    _selectedExpenseType = widget.defaultExpenseType ?? ExpenseType.Necessary;
    if (widget.isInvestment) {
      _selectedType = TransactionType.Investment;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _suggestCategory() async {
    final title = _titleController.text.toLowerCase();
    if (title.isEmpty || _selectedCategory != null) return;

    final autoTagRulesAsync = ref.read(autoTagRuleProvider);
    await autoTagRulesAsync.whenData((rules) async {
      for (var rule in rules) {
        if (title.contains(rule.keyword.toLowerCase())) {
          await rule.targetCategory.load();
          final category = rule.targetCategory.value;
          if (category != null && mounted) {
            setState(() {
              _selectedCategory = category;
            });
          }
          break;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(budgetCategoryProvider);
    final incomeCategoriesAsync = ref.watch(incomeCategoryProvider);
    final investmentCategoriesAsync = ref.watch(investmentCategoryProvider);

    return AlertDialog(
      backgroundColor: const Color(0xFF1E1E1E),
      title: Text(
        "Nova Transação",
        style: const TextStyle(color: Colors.white),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Título (com sugestão automática de categoria)
              TextFormField(
                controller: _titleController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: "Descrição (Ex: Uber)",
                  labelStyle: TextStyle(color: Colors.grey),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.grey),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.amber),
                  ),
                ),
                validator: (v) => v!.isEmpty ? "Obrigatório" : null,
                onChanged: (_) {
                  _suggestCategory();
                },
              ),
              const SizedBox(height: 15),

              // 2. Valor
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: "Valor (R\$)",
                  labelStyle: TextStyle(color: Colors.grey),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.grey),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.amber),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return "Obrigatório";
                  if (double.tryParse(v.replaceAll(',', '.')) == null)
                    return "Número inválido";
                  return null;
                },
              ),
              const SizedBox(height: 15),

              // 3. Categoria (obrigatória apenas para despesas)
              if (_selectedType == TransactionType.Expense)
                categoriesAsync.when(
                  data: (categories) {
                    if (categories.isEmpty) {
                      return const Text(
                        "Nenhuma categoria cadastrada.",
                        style: TextStyle(color: Colors.grey),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DropdownButtonFormField<BudgetCategory>(
                          value: _selectedCategory,
                          dropdownColor: const Color(0xFF2C2C2C),
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            labelText: "Categoria *",
                            labelStyle: const TextStyle(color: Colors.grey),
                            errorText:
                                _selectedCategory == null &&
                                    _selectedType == TransactionType.Expense
                                ? "Obrigatório"
                                : null,
                          ),
                          items: categories.map((cat) {
                            return DropdownMenuItem(
                              value: cat,
                              child: Text(cat.name),
                            );
                          }).toList(),
                          onChanged: (val) =>
                              setState(() => _selectedCategory = val),
                        ),
                        // Preview do impacto no orçamento
                        if (_selectedCategory != null &&
                            _amountController.text.isNotEmpty)
                          _buildBudgetImpactPreview(ref),
                      ],
                    );
                  },
                  loading: () => const CircularProgressIndicator(),
                  error: (e, _) => Text(
                    "Erro categorias: $e",
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              // Categoria para receitas (obrigatória)
              if (_selectedType == TransactionType.Income)
                incomeCategoriesAsync.when(
                  data: (categories) {
                    if (categories.isEmpty) {
                      return const Text(
                        "Nenhuma categoria de receita cadastrada.",
                        style: TextStyle(color: Colors.grey),
                      );
                    }
                    return DropdownButtonFormField<IncomeCategory>(
                      value: _selectedIncomeCategory,
                      dropdownColor: const Color(0xFF2C2C2C),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: "Categoria *",
                        labelStyle: const TextStyle(color: Colors.grey),
                        errorText:
                            _selectedIncomeCategory == null &&
                                _selectedType == TransactionType.Income
                            ? "Obrigatório"
                            : null,
                      ),
                      items: categories.map((cat) {
                        return DropdownMenuItem(
                          value: cat,
                          child: Text(cat.name),
                        );
                      }).toList(),
                      onChanged: (val) =>
                          setState(() => _selectedIncomeCategory = val),
                    );
                  },
                  loading: () => const CircularProgressIndicator(),
                  error: (e, _) => Text(
                    "Erro categorias: $e",
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              // Categoria para investimentos (obrigatória)
              if (_selectedType == TransactionType.Investment)
                investmentCategoriesAsync.when(
                  data: (categories) {
                    if (categories.isEmpty) {
                      return const Text(
                        "Nenhuma categoria de investimento cadastrada.",
                        style: TextStyle(color: Colors.grey),
                      );
                    }
                    return DropdownButtonFormField<InvestmentCategory>(
                      value: _selectedInvestmentCategory,
                      dropdownColor: const Color(0xFF2C2C2C),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: "Categoria *",
                        labelStyle: const TextStyle(color: Colors.grey),
                        errorText:
                            _selectedInvestmentCategory == null &&
                                _selectedType == TransactionType.Investment
                            ? "Obrigatório"
                            : null,
                      ),
                      items: categories.map((cat) {
                        return DropdownMenuItem(
                          value: cat,
                          child: Text(cat.name),
                        );
                      }).toList(),
                      onChanged: (val) =>
                          setState(() => _selectedInvestmentCategory = val),
                    );
                  },
                  loading: () => const CircularProgressIndicator(),
                  error: (e, _) => Text(
                    "Erro categorias: $e",
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              const SizedBox(height: 15),

              // 4. Cartão (opcional, só para despesas)
              if (_selectedType == TransactionType.Expense)
                ref
                    .watch(creditCardProvider)
                    .when(
                      data: (cards) {
                        if (cards.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return DropdownButtonFormField<CreditCard>(
                          value: _selectedCard,
                          dropdownColor: const Color(0xFF2C2C2C),
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: "Cartão (Opcional)",
                            labelStyle: TextStyle(color: Colors.grey),
                          ),
                          items: [
                            const DropdownMenuItem<CreditCard>(
                              value: null,
                              child: Text('Nenhum'),
                            ),
                            ...cards.where((c) => c.isActive).map((card) {
                              return DropdownMenuItem(
                                value: card,
                                child: Text(card.name),
                              );
                            }),
                          ],
                          onChanged: (val) =>
                              setState(() => _selectedCard = val),
                        );
                      },
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                    ),
              const SizedBox(height: 15),

              // 5. É uma assinatura? (só para despesas)
              if (_selectedType == TransactionType.Expense)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CheckboxListTile(
                      title: const Text(
                        "É uma assinatura?",
                        style: TextStyle(color: Colors.white),
                      ),
                      value: _isSubscription,
                      onChanged: (val) {
                        setState(() {
                          _isSubscription = val ?? false;
                          if (!_isSubscription) {
                            _selectedSubscription = null;
                          }
                        });
                      },
                      activeColor: Colors.amber,
                      checkColor: Colors.black,
                      contentPadding: EdgeInsets.zero,
                    ),
                    // Seleção de assinatura existente
                    if (_isSubscription)
                      ref
                          .watch(subscriptionProvider)
                          .when(
                            data: (subscriptions) {
                              if (subscriptions.isEmpty) {
                                return const Text(
                                  "Nenhuma assinatura cadastrada",
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 12,
                                  ),
                                );
                              }
                              return DropdownButtonFormField<Subscription>(
                                value: _selectedSubscription,
                                dropdownColor: const Color(0xFF2C2C2C),
                                style: const TextStyle(color: Colors.white),
                                decoration: const InputDecoration(
                                  labelText: "Assinatura (Opcional)",
                                  labelStyle: TextStyle(color: Colors.grey),
                                ),
                                items: [
                                  const DropdownMenuItem<Subscription>(
                                    value: null,
                                    child: Text('Nenhuma'),
                                  ),
                                  ...subscriptions.where((s) => s.isActive).map(
                                    (sub) {
                                      return DropdownMenuItem(
                                        value: sub,
                                        child: Text(sub.name),
                                      );
                                    },
                                  ),
                                ],
                                onChanged: (val) async {
                                  if (val != null) {
                                    await val.category.load();
                                    await val.card.load();
                                    setState(() {
                                      _selectedSubscription = val;
                                      _selectedCategory = val.category.value;
                                      _selectedCard = val.card.value;
                                      _amountController.text = val.amount
                                          .toString();
                                    });
                                  } else {
                                    setState(() {
                                      _selectedSubscription = null;
                                    });
                                  }
                                },
                              );
                            },
                            loading: () => const SizedBox.shrink(),
                            error: (_, __) => const SizedBox.shrink(),
                          ),
                  ],
                ),
              const SizedBox(height: 15),

              // 6. Se for Despesa, mostra Opções Extras
              if (_selectedType == TransactionType.Expense &&
                  !widget.isInvestment) ...[
                const Text(
                  "Tipo de Gasto",
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    InkWell(
                      onTap: () => setState(
                        () => _selectedExpenseType = ExpenseType.Necessary,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Radio<ExpenseType>(
                            value: ExpenseType.Necessary,
                            groupValue: _selectedExpenseType,
                            onChanged: (val) =>
                                setState(() => _selectedExpenseType = val!),
                            activeColor: Colors.amber,
                          ),
                          const Text(
                            "Essencial",
                            style: TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => setState(
                        () => _selectedExpenseType = ExpenseType.Superfluous,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Radio<ExpenseType>(
                            value: ExpenseType.Superfluous,
                            groupValue: _selectedExpenseType,
                            onChanged: (val) =>
                                setState(() => _selectedExpenseType = val!),
                            activeColor: Colors.amber,
                          ),
                          const Text(
                            "Supérfluo",
                            style: TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                CheckboxListTile(
                  title: const Text(
                    "Custo Fixo Mensal?",
                    style: TextStyle(color: Colors.white),
                  ),
                  value: _isFixedCost,
                  onChanged: (val) => setState(() => _isFixedCost = val!),
                  activeColor: Colors.amber,
                  checkColor: Colors.black,
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancelar", style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: _save,
          style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
          child: const Text(
            "Salvar",
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _buildBudgetImpactPreview(WidgetRef ref) {
    final spendingAsync = ref.watch(categorySpendingProvider);
    final amount = double.tryParse(_amountController.text.replaceAll(',', '.'));
    if (amount == null || _selectedCategory == null) {
      return const SizedBox.shrink();
    }

    return spendingAsync.when(
      data: (spendingMap) {
        final currentSpending = spendingMap[_selectedCategory] ?? 0.0;
        final newSpending = currentSpending + amount;
        final limit = _selectedCategory!.budgetLimit;
        final newPercentage = limit > 0 ? (newSpending / limit * 100) : 0.0;

        final currency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

        Color impactColor = Colors.green;
        String impactText = "Dentro do limite";
        if (newSpending > limit) {
          impactColor = Colors.red;
          impactText = "LIMITE EXCEDIDO";
        } else if (newPercentage >= 80) {
          impactColor = Colors.orange;
          impactText = "ATENÇÃO: Próximo do limite";
        }

        return Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: impactColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: impactColor.withOpacity(0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Impacto no Orçamento",
                style: TextStyle(
                  color: impactColor,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "Atual: ${currency.format(currentSpending)} / ${currency.format(limit)}",
                style: const TextStyle(color: Colors.grey, fontSize: 11),
              ),
              Text(
                "Após: ${currency.format(newSpending)} / ${currency.format(limit)} (${newPercentage.toStringAsFixed(1)}%)",
                style: TextStyle(
                  color: impactColor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (impactText != "Dentro do limite")
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    impactText,
                    style: TextStyle(
                      color: impactColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (e, _) => const SizedBox.shrink(),
    );
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;

    // Validar categoria obrigatória
    if (_selectedType == TransactionType.Expense && _selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Selecione uma categoria de despesa"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (_selectedType == TransactionType.Income &&
        _selectedIncomeCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Selecione uma categoria de receita"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (_selectedType == TransactionType.Investment &&
        _selectedInvestmentCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Selecione uma categoria de investimento"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final amount = double.parse(_amountController.text.replaceAll(',', '.'));

    // --- DOPPELGÄNGER SABOTAGE CHECK ---
    if (_selectedType == TransactionType.Expense &&
        _selectedExpenseType == ExpenseType.Superfluous) {
      final succumb = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.grey[900],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Colors.deepPurple, width: 2),
          ),
          title: const Row(
            children: [
              Icon(Icons.psychology_alt, color: Colors.deepPurpleAccent),
              SizedBox(width: 10),
              Text(
                "O Doppelgänger Sussurra...",
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "\"Isso... alimente-me com seu futuro. Gaste esse dinheiro com bobagens...\"",
                style: TextStyle(
                  color: Colors.deepPurple[100],
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                "⚠️ Este gasto aumentará a força da sua Sombra!",
                style: TextStyle(color: Colors.redAccent, fontSize: 12),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx, false); // Resistiu
              },
              child: const Text(
                "RESISTIR (Não Comprar)",
                style: TextStyle(color: Colors.greenAccent),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx, true); // Sucumbiu
              },
              child: const Text(
                "COMPRAR (Alimentar Sombra)",
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
          ],
        ),
      );

      if (succumb == null || !succumb) {
        // Resistiu!
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("🛡️ Você resistiu à tentação! A Sombra recua."),
              backgroundColor: Colors.green,
            ),
          );
        }
        return;
      } else {
        // Sucumbiu -> Feed Shadow
        final shadowXP = (amount / 10).ceil().toDouble();
        ref.read(playerControllerProvider.notifier).addShadowXP(shadowXP);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("👻 A Sombra cresceu +${shadowXP.toInt()} XP."),
              backgroundColor: Colors.deepPurple,
            ),
          );
        }
      }
    }

    ref
        .read(transactionControllerProvider.notifier)
        .addTransaction(
          title: _titleController.text,
          amount: amount,
          type: _selectedType,
          category: _selectedCategory,
          incomeCategory: _selectedIncomeCategory,
          investmentCategory: _selectedInvestmentCategory,
          expenseType: _selectedExpenseType,
          isFixedCost: _isFixedCost,
          card: _selectedCard,
          isSubscription: _isSubscription,
          subscription: _selectedSubscription,
        );

    if (mounted) Navigator.pop(context);
  }
}
