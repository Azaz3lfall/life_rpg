import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import '../models/models.dart';
import '../providers/player_provider.dart';
import '../providers/financial_provider.dart';
// import 'add_transaction_dialog.dart';
// import 'add_goal_dialog.dart';

class TreasuryScreen extends ConsumerWidget {
  const TreasuryScreen({super.key});

  String _formatCurrency(double value) {
    final format = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    return format.format(value);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playerAsync = ref.watch(playerStreamProvider);
    final transactionsAsync = ref.watch(transactionProvider);
    final goalsAsync = ref.watch(goalProvider);

    return Scaffold(
      backgroundColor: Colors.black, // Darker bg for finance
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- WEALTH CARD ---
            Card(
              color: const Color(0xFF1E1E1E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    const Text(
                      'PATRIMÔNIO TOTAL',
                      style: TextStyle(
                        color: Colors.white54,
                        letterSpacing: 2,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    playerAsync.when(
                      data: (player) => Text(
                        _formatCurrency(player?.totalWealth ?? 0.0),
                        style: const TextStyle(
                          color: Color(0xFF00E676), // Green
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      loading: () => const CircularProgressIndicator(),
                      error: (_, __) => const Text('Erro'),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _ActionButton(
                          icon: Icons.remove,
                          label: 'Gastar',
                          color: Colors.redAccent,
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (_) => const AddTransactionDialog(
                                type: TransactionType.Expense,
                              ),
                            );
                          },
                        ),
                        _ActionButton(
                          icon: Icons.add,
                          label: 'Ganhar',
                          color: Colors.greenAccent,
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (_) => const AddTransactionDialog(
                                type: TransactionType.Income,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // --- GOALS SECTION ---
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'METAS FINANCEIRAS',
                  style: TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add, color: Colors.blueAccent),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => const AddGoalDialog(),
                    );
                  },
                ),
              ],
            ),
            goalsAsync.when(
              data: (goals) {
                if (goals.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Nenhuma meta definida.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }
                return Column(
                  children: goals.map((goal) => _GoalCard(goal: goal)).toList(),
                );
              },
              loading: () => const Center(child: LinearProgressIndicator()),
              error: (e, _) => Text('Erro: $e'),
            ),

            const SizedBox(height: 24),

            // --- RECENT TRANSACTIONS ---
            const Text(
              'HISTÓRICO RECENTE',
              style: TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            transactionsAsync.when(
              data: (txs) {
                if (txs.isEmpty) {
                  return const Text(
                    'Nenhuma transação.',
                    style: TextStyle(color: Colors.grey),
                  );
                }
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: txs.length,
                  itemBuilder: (context, index) {
                    final tx = txs[index];
                    final isExpense = tx.type == TransactionType.Expense;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: isExpense
                            ? Colors.red.withOpacity(0.2)
                            : Colors.green.withOpacity(0.2),
                        child: Icon(
                          isExpense ? Icons.arrow_downward : Icons.arrow_upward,
                          color: isExpense
                              ? Colors.redAccent
                              : Colors.greenAccent,
                          size: 16,
                        ),
                      ),
                      title: Text(
                        tx.title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        DateFormat('dd/MM/yyyy HH:mm').format(tx.date),
                        style: const TextStyle(fontSize: 10),
                      ),
                      trailing: Text(
                        '${isExpense ? "-" : "+"} ${_formatCurrency(tx.amount)}',
                        style: TextStyle(
                          color: isExpense
                              ? Colors.redAccent
                              : Colors.greenAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const SizedBox(),
              error: (e, _) => Text('Erro: $e'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalCard extends ConsumerWidget {
  final Goal goal;
  const _GoalCard({required this.goal});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    double percent = 0.0;
    if (goal.targetValue > 0 && goal.currentValue >= 0) {
      percent = (goal.currentValue / goal.targetValue).clamp(0.0, 1.0);
    }
    if (!percent.isFinite) percent = 0.0;
    // NumberFormat currency if unit is R$
    String formatValue(double v) {
      if (goal.unit == 'R\$') {
        return NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(v);
      }
      return '${v.toStringAsFixed(1)} ${goal.unit}';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white10,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  goal.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.edit, size: 16),
                  onPressed: () {
                    // Open edit/update progress dialog
                    showDialog(
                      context: context,
                      builder: (_) => AddGoalDialog(goalToEdit: goal),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearPercentIndicator(
              lineHeight: 14.0,
              percent: percent,
              center: Text(
                '${(percent * 100).toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 10.0,
                  fontWeight: FontWeight.bold,
                ),
              ),
              barRadius: const Radius.circular(7),
              progressColor: percent >= 1.0 ? Colors.green : Colors.blueAccent,
              backgroundColor: Colors.grey[800],
            ),
            const SizedBox(height: 4),
            Text(
              '${formatValue(goal.currentValue)} / ${formatValue(goal.targetValue)}',
              style: const TextStyle(fontSize: 12, color: Colors.white54),
            ),
          ],
        ),
      ),
    );
  }
}

// Placeholder for dialogs to prevent analysis errors until they are created
// We will create separate files for them, but for 'write_to_file' flow, I will just comment them out in imports
// and implement them right after.
// Actually, I can't check 'add_transaction_dialog.dart' and 'add_goal_dialog.dart' content here.
// I need those files to exist or code won't compile.
// I will create simple placeholders below or in next steps.
class AddTransactionDialog extends ConsumerStatefulWidget {
  final TransactionType type;
  const AddTransactionDialog({super.key, required this.type});

  @override
  ConsumerState<AddTransactionDialog> createState() =>
      _AddTransactionDialogState();
}

class _AddTransactionDialogState extends ConsumerState<AddTransactionDialog> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.type == TransactionType.Expense
            ? 'Nova Despesa'
            : 'Nova Receita',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Descrição'),
          ),
          TextField(
            controller: _amountController,
            decoration: const InputDecoration(labelText: 'Valor (R\$)'),
            keyboardType: TextInputType.number,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () {
            final amount =
                double.tryParse(_amountController.text.replaceAll(',', '.')) ??
                0.0;
            if (_titleController.text.isNotEmpty && amount > 0) {
              ref
                  .read(transactionProvider.notifier)
                  .addTransaction(
                    title: _titleController.text,
                    amount: amount,
                    type: widget.type,
                  );
              Navigator.pop(context);
            }
          },
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}

class AddGoalDialog extends ConsumerStatefulWidget {
  final Goal? goalToEdit;
  const AddGoalDialog({super.key, this.goalToEdit});

  @override
  ConsumerState<AddGoalDialog> createState() => _AddGoalDialogState();
}

class _AddGoalDialogState extends ConsumerState<AddGoalDialog> {
  final _titleController = TextEditingController();
  final _targetController = TextEditingController();
  final _currentController = TextEditingController(text: '0');
  final _unitController = TextEditingController(text: 'R\$');

  @override
  void initState() {
    super.initState();
    if (widget.goalToEdit != null) {
      _titleController.text = widget.goalToEdit!.title;
      _targetController.text = widget.goalToEdit!.targetValue.toString();
      _currentController.text = widget.goalToEdit!.currentValue.toString();
      _unitController.text = widget.goalToEdit!.unit;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.goalToEdit == null ? 'Nova Meta' : 'Atualizar Meta'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Título'),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _currentController,
                    decoration: const InputDecoration(labelText: 'Atual'),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _targetController,
                    decoration: const InputDecoration(labelText: 'Meta'),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            TextField(
              controller: _unitController,
              decoration: const InputDecoration(labelText: 'Unidade (Ex: R\$)'),
            ),
          ],
        ),
      ),
      actions: [
        if (widget.goalToEdit != null)
          TextButton(
            onPressed: () {
              ref.read(goalProvider.notifier).deleteGoal(widget.goalToEdit!);
              Navigator.pop(context);
            },
            child: const Text('Excluir', style: TextStyle(color: Colors.red)),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () {
            final target = double.tryParse(_targetController.text) ?? 0;
            final current = double.tryParse(_currentController.text) ?? 0;

            if (_titleController.text.isNotEmpty && target > 0) {
              if (widget.goalToEdit == null) {
                ref
                    .read(goalProvider.notifier)
                    .addGoal(
                      _titleController.text,
                      target,
                      _unitController.text,
                    );
              } else {
                // Hacky update for now, ideally notifier has specific updateGoal
                // But we only have updateProgress exposed
                // For full edit, we might need updateGoal.
                // For now let's just update progress.
                ref
                    .read(goalProvider.notifier)
                    .updateProgress(widget.goalToEdit!, current);

                // If we want to update title/target we need a method in notifier.
                // Since I didn't add editGoal(Goal) in provider, I will skip full edit for now or quickly add it.
                // Actually, updateProgress updates the goal object in ISAR if we modify it locally first?
                // No, Isar needs to put() the modified object.
                // Let's modify the object in place here (dirty) and call updateProgress logic which does put.
                widget.goalToEdit!
                  ..title = _titleController.text
                  ..targetValue = target
                  ..unit = _unitController.text;
                // Calling updateProgress calls isar.put(goal), saving all fields.
                ref
                    .read(goalProvider.notifier)
                    .updateProgress(widget.goalToEdit!, current);
              }
              Navigator.pop(context);
            }
          },
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}
