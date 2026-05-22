import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../providers/financial_provider.dart';

class SubscriptionsManagementScreen extends ConsumerWidget {
  const SubscriptionsManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subscriptionsAsync = ref.watch(subscriptionProvider);
    final categoriesAsync = ref.watch(budgetCategoryProvider);
    final cardsAsync = ref.watch(creditCardProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text('Gerenciar Assinaturas'),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.amber),
            onPressed: () => _showAddSubscriptionDialog(
              context,
              ref,
              categoriesAsync,
              cardsAsync,
            ),
          ),
        ],
      ),
      body: subscriptionsAsync.when(
        data: (subscriptions) {
          if (subscriptions.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.subscriptions,
                    size: 64,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Nenhuma assinatura cadastrada',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () => _showAddSubscriptionDialog(
                      context,
                      ref,
                      categoriesAsync,
                      cardsAsync,
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Adicionar Assinatura'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber,
                      foregroundColor: Colors.black,
                    ),
                  ),
                ],
              ),
            );
          }

          // Calcula total mensal
          double totalMonthly = 0.0;
          for (var sub in subscriptions.where((s) => s.isActive)) {
            totalMonthly += sub.amount;
          }

          // Ordena por dia de cobrança
          final sortedSubs = List<Subscription>.from(subscriptions)
            ..sort((a, b) => a.billingDay.compareTo(b.billingDay));

          return Column(
            children: [
              // Total mensal
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E1E),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Mensal:',
                      style: TextStyle(color: Colors.grey),
                    ),
                    Text(
                      NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$')
                          .format(totalMonthly),
                      style: const TextStyle(
                        color: Colors.amber,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: sortedSubs.length,
                  itemBuilder: (context, index) {
                    final subscription = sortedSubs[index];
                    return _SubscriptionTile(
                      subscription: subscription,
                      onToggle: () {
                        ref
                            .read(subscriptionControllerProvider.notifier)
                            .toggleActive(subscription);
                      },
                      onEdit: () => _showEditSubscriptionDialog(
                        context,
                        ref,
                        subscription,
                        categoriesAsync,
                        cardsAsync,
                      ),
                      onDelete: () => _showDeleteConfirmation(
                        context,
                        ref,
                        subscription,
                      ),
                      onGenerateTransaction: () => _generateTransaction(
                        context,
                        ref,
                        subscription,
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erro: $e')),
      ),
    );
  }

  void _showAddSubscriptionDialog(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<BudgetCategory>> categoriesAsync,
    AsyncValue<List<CreditCard>> cardsAsync,
  ) {
    final nameController = TextEditingController();
    final amountController = TextEditingController();
    final dayController = TextEditingController();
    BudgetCategory? selectedCategory;
    CreditCard? selectedCard;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          title: const Text(
            'Nova Assinatura',
            style: TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Nome',
                    labelStyle: TextStyle(color: Colors.grey),
                    hintText: 'Ex: Netflix',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: amountController,
                  style: const TextStyle(color: Colors.white),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Valor Mensal (R\$)',
                    labelStyle: TextStyle(color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: dayController,
                  style: const TextStyle(color: Colors.white),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Dia de Cobrança (1-31)',
                    labelStyle: TextStyle(color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 16),
                categoriesAsync.when(
                  data: (categories) {
                    if (categories.isEmpty) {
                      return const Text(
                        'Nenhuma categoria cadastrada',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      );
                    }
                    return DropdownButtonFormField<BudgetCategory>(
                      value: selectedCategory,
                      dropdownColor: const Color(0xFF2C2C2C),
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Categoria',
                        labelStyle: TextStyle(color: Colors.grey),
                      ),
                      items: categories.map((cat) {
                        return DropdownMenuItem(
                          value: cat,
                          child: Text(cat.name),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => selectedCategory = val),
                    );
                  },
                  loading: () => const CircularProgressIndicator(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 16),
                cardsAsync.when(
                  data: (cards) {
                    if (cards.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return DropdownButtonFormField<CreditCard>(
                      value: selectedCard,
                      dropdownColor: const Color(0xFF2C2C2C),
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Cartão (Opcional)',
                        labelStyle: TextStyle(color: Colors.grey),
                      ),
                      items: [
                        const DropdownMenuItem<CreditCard>(
                          value: null,
                          child: Text('Nenhum'),
                        ),
                        ...cards.map((card) {
                          return DropdownMenuItem(
                            value: card,
                            child: Text(card.name),
                          );
                        }),
                      ],
                      onChanged: (val) => setState(() => selectedCard = val),
                    );
                  },
                  loading: () => const CircularProgressIndicator(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                final amount = double.tryParse(
                  amountController.text.replaceAll(',', '.'),
                );
                final day = int.tryParse(dayController.text);

                if (nameController.text.isNotEmpty &&
                    amount != null &&
                    day != null &&
                    day >= 1 &&
                    day <= 31) {
                  ref
                      .read(subscriptionControllerProvider.notifier)
                      .addSubscription(
                        name: nameController.text,
                        amount: amount,
                        billingDay: day,
                        category: selectedCategory,
                        card: selectedCard,
                      );
                  Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
              child: const Text(
                'Salvar',
                style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditSubscriptionDialog(
    BuildContext context,
    WidgetRef ref,
    Subscription subscription,
    AsyncValue<List<BudgetCategory>> categoriesAsync,
    AsyncValue<List<CreditCard>> cardsAsync,
  ) async {
    final nameController = TextEditingController(text: subscription.name);
    final amountController = TextEditingController(text: subscription.amount.toString());
    final dayController = TextEditingController(text: subscription.billingDay.toString());
    
    await subscription.category.load();
    await subscription.card.load();
    BudgetCategory? selectedCategory = subscription.category.value;
    CreditCard? selectedCard = subscription.card.value;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          title: const Text(
            'Editar Assinatura',
            style: TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Nome',
                    labelStyle: TextStyle(color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: amountController,
                  style: const TextStyle(color: Colors.white),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Valor Mensal (R\$)',
                    labelStyle: TextStyle(color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: dayController,
                  style: const TextStyle(color: Colors.white),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Dia de Cobrança (1-31)',
                    labelStyle: TextStyle(color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 16),
                categoriesAsync.when(
                  data: (categories) {
                    return DropdownButtonFormField<BudgetCategory>(
                      value: selectedCategory,
                      dropdownColor: const Color(0xFF2C2C2C),
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Categoria',
                        labelStyle: TextStyle(color: Colors.grey),
                      ),
                      items: categories.map((cat) {
                        return DropdownMenuItem(
                          value: cat,
                          child: Text(cat.name),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => selectedCategory = val),
                    );
                  },
                  loading: () => const CircularProgressIndicator(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 16),
                cardsAsync.when(
                  data: (cards) {
                    return DropdownButtonFormField<CreditCard>(
                      value: selectedCard,
                      dropdownColor: const Color(0xFF2C2C2C),
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Cartão (Opcional)',
                        labelStyle: TextStyle(color: Colors.grey),
                      ),
                      items: [
                        const DropdownMenuItem<CreditCard>(
                          value: null,
                          child: Text('Nenhum'),
                        ),
                        ...cards.map((card) {
                          return DropdownMenuItem(
                            value: card,
                            child: Text(card.name),
                          );
                        }),
                      ],
                      onChanged: (val) => setState(() => selectedCard = val),
                    );
                  },
                  loading: () => const CircularProgressIndicator(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                final amount = double.tryParse(
                  amountController.text.replaceAll(',', '.'),
                );
                final day = int.tryParse(dayController.text);

                if (nameController.text.isNotEmpty &&
                    amount != null &&
                    day != null &&
                    day >= 1 &&
                    day <= 31) {
                  subscription.name = nameController.text;
                  subscription.amount = amount;
                  subscription.billingDay = day;
                  subscription.category.value = selectedCategory;
                  subscription.card.value = selectedCard;
                  ref
                      .read(subscriptionControllerProvider.notifier)
                      .updateSubscription(subscription);
                  Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
              child: const Text(
                'Salvar',
                style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(
    BuildContext context,
    WidgetRef ref,
    Subscription subscription,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text(
          'Excluir Assinatura?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Tem certeza que deseja excluir "${subscription.name}"?',
          style: const TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              ref
                  .read(subscriptionControllerProvider.notifier)
                  .deleteSubscription(subscription.id);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text(
              'Excluir',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _generateTransaction(
    BuildContext context,
    WidgetRef ref,
    Subscription subscription,
  ) async {
    await subscription.category.load();
    await subscription.card.load();

    final transactionNotifier = ref.read(transactionControllerProvider.notifier);

    final now = DateTime.now();
    final transactionDate = DateTime(now.year, now.month, subscription.billingDay);

    await transactionNotifier.addTransaction(
      title: subscription.name,
      amount: subscription.amount,
      type: TransactionType.Expense,
      category: subscription.category.value,
      card: subscription.card.value,
      isSubscription: true,
      subscription: subscription,
      date: transactionDate,
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Transação gerada para ${subscription.name}'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }
}

class _SubscriptionTile extends StatelessWidget {
  final Subscription subscription;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onGenerateTransaction;

  const _SubscriptionTile({
    required this.subscription,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    required this.onGenerateTransaction,
  });

  String _getNextBillingDate() {
    final now = DateTime.now();
    final currentDay = now.day;
    final billingDay = subscription.billingDay;

    if (currentDay < billingDay) {
      // Ainda não passou o dia de cobrança deste mês
      return DateTime(now.year, now.month, billingDay)
          .toString()
          .substring(0, 10);
    } else {
      // Já passou, próxima cobrança é no próximo mês
      final nextMonth = DateTime(now.year, now.month + 1, billingDay);
      return nextMonth.toString().substring(0, 10);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: subscription.isActive
              ? Colors.amber.withOpacity(0.3)
              : Colors.grey.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.subscriptions,
                color: subscription.isActive ? Colors.amber : Colors.grey,
                size: 32,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subscription.name,
                      style: TextStyle(
                        color: subscription.isActive ? Colors.white : Colors.grey,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Dia ${subscription.billingDay} • ${currency.format(subscription.amount)}/mês',
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Próxima: ${_getNextBillingDate()}',
                      style: const TextStyle(
                        color: Colors.greenAccent,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: subscription.isActive,
                onChanged: (_) => onToggle(),
                activeColor: Colors.amber,
              ),
              PopupMenuButton(
                icon: const Icon(Icons.more_vert, color: Colors.grey),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    child: const Text('Gerar Transação'),
                    onTap: () => Future.delayed(
                      const Duration(milliseconds: 100),
                      onGenerateTransaction,
                    ),
                  ),
                  PopupMenuItem(
                    child: const Text('Editar'),
                    onTap: () => Future.delayed(
                      const Duration(milliseconds: 100),
                      onEdit,
                    ),
                  ),
                  PopupMenuItem(
                    child: const Text('Excluir', style: TextStyle(color: Colors.red)),
                    onTap: () => Future.delayed(
                      const Duration(milliseconds: 100),
                      onDelete,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
