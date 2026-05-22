import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../providers/financial_provider.dart';

class CardsManagementScreen extends ConsumerWidget {
  const CardsManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cardsAsync = ref.watch(creditCardProvider);
    final transactionsAsync = ref.watch(transactionProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text('Gerenciar Cartões'),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.amber),
            onPressed: () => _showAddCardDialog(context, ref),
          ),
        ],
      ),
      body: cardsAsync.when(
        data: (cards) {
          if (cards.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.credit_card,
                    size: 64,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Nenhum cartão cadastrado',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () => _showAddCardDialog(context, ref),
                    icon: const Icon(Icons.add),
                    label: const Text('Adicionar Cartão'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber,
                      foregroundColor: Colors.black,
                    ),
                  ),
                ],
              ),
            );
          }

          return transactionsAsync.when(
            data: (transactions) {
              // Calcula gastos por cartão no mês atual
              final now = DateTime.now();
              final startOfMonth = DateTime(now.year, now.month, 1);
              final monthlyTransactions = transactions.where((tx) =>
                  tx.date.isAfter(startOfMonth.subtract(const Duration(days: 1))));

              return FutureBuilder<Map<int, double>>(
                future: () async {
                  final spendingMap = <int, double>{};
                  for (var tx in monthlyTransactions) {
                    await tx.card.load();
                    if (tx.card.value != null) {
                      final cardId = tx.card.value!.id;
                      spendingMap[cardId] = (spendingMap[cardId] ?? 0.0) + tx.amount;
                    }
                  }
                  return spendingMap;
                }(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final spendingMap = snapshot.data!;

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: cards.length,
                    itemBuilder: (context, index) {
                      final card = cards[index];
                      final totalSpent = spendingMap[card.id] ?? 0.0;

                      return _CardTile(
                        card: card,
                        totalSpent: totalSpent,
                        onToggle: () {
                          ref
                              .read(creditCardControllerProvider.notifier)
                              .toggleActive(card);
                        },
                        onEdit: () => _showEditCardDialog(context, ref, card),
                        onDelete: () => _showDeleteConfirmation(context, ref, card),
                      );
                    },
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Erro: $e')),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erro: $e')),
      ),
    );
  }

  void _showAddCardDialog(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    CardType selectedType = CardType.Credit;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          title: const Text(
            'Novo Cartão',
            style: TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Nome do Cartão',
                  labelStyle: TextStyle(color: Colors.grey),
                  hintText: 'Ex: Nubank',
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Tipo',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  InkWell(
                    onTap: () => setState(() => selectedType = CardType.Credit),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Radio<CardType>(
                          value: CardType.Credit,
                          groupValue: selectedType,
                          onChanged: (val) => setState(() => selectedType = val!),
                          activeColor: Colors.amber,
                        ),
                        const Text(
                          'Crédito',
                          style: TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => setState(() => selectedType = CardType.Debit),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Radio<CardType>(
                          value: CardType.Debit,
                          groupValue: selectedType,
                          onChanged: (val) => setState(() => selectedType = val!),
                          activeColor: Colors.amber,
                        ),
                        const Text(
                          'Débito',
                          style: TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => setState(() => selectedType = CardType.Both),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Radio<CardType>(
                          value: CardType.Both,
                          groupValue: selectedType,
                          onChanged: (val) => setState(() => selectedType = val!),
                          activeColor: Colors.amber,
                        ),
                        const Text(
                          'Ambos',
                          style: TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.isNotEmpty) {
                  ref
                      .read(creditCardControllerProvider.notifier)
                      .addCard(
                        name: nameController.text,
                        type: selectedType,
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

  void _showEditCardDialog(BuildContext context, WidgetRef ref, CreditCard card) {
    final nameController = TextEditingController(text: card.name);
    CardType selectedType = card.type;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          title: const Text(
            'Editar Cartão',
            style: TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Nome do Cartão',
                  labelStyle: TextStyle(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Tipo',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  InkWell(
                    onTap: () => setState(() => selectedType = CardType.Credit),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Radio<CardType>(
                          value: CardType.Credit,
                          groupValue: selectedType,
                          onChanged: (val) => setState(() => selectedType = val!),
                          activeColor: Colors.amber,
                        ),
                        const Text(
                          'Crédito',
                          style: TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => setState(() => selectedType = CardType.Debit),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Radio<CardType>(
                          value: CardType.Debit,
                          groupValue: selectedType,
                          onChanged: (val) => setState(() => selectedType = val!),
                          activeColor: Colors.amber,
                        ),
                        const Text(
                          'Débito',
                          style: TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => setState(() => selectedType = CardType.Both),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Radio<CardType>(
                          value: CardType.Both,
                          groupValue: selectedType,
                          onChanged: (val) => setState(() => selectedType = val!),
                          activeColor: Colors.amber,
                        ),
                        const Text(
                          'Ambos',
                          style: TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.isNotEmpty) {
                  card.name = nameController.text;
                  card.type = selectedType;
                  ref
                      .read(creditCardControllerProvider.notifier)
                      .updateCard(card);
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
    CreditCard card,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text(
          'Excluir Cartão?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Tem certeza que deseja excluir "${card.name}"?',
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
                  .read(creditCardControllerProvider.notifier)
                  .deleteCard(card.id);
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
}

class _CardTile extends StatelessWidget {
  final CreditCard card;
  final double totalSpent;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CardTile({
    required this.card,
    required this.totalSpent,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  String _getTypeText() {
    switch (card.type) {
      case CardType.Credit:
        return 'Crédito';
      case CardType.Debit:
        return 'Débito';
      case CardType.Both:
        return 'Crédito/Débito';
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
          color: card.isActive
              ? Colors.amber.withOpacity(0.3)
              : Colors.grey.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.credit_card,
            color: card.isActive ? Colors.amber : Colors.grey,
            size: 32,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  card.name,
                  style: TextStyle(
                    color: card.isActive ? Colors.white : Colors.grey,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _getTypeText(),
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
                if (totalSpent > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Gasto no mês: ${currency.format(totalSpent)}',
                    style: const TextStyle(
                      color: Colors.greenAccent,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Switch(
            value: card.isActive,
            onChanged: (_) => onToggle(),
            activeColor: Colors.amber,
          ),
          PopupMenuButton(
            icon: const Icon(Icons.more_vert, color: Colors.grey),
            itemBuilder: (context) => [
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
    );
  }
}
