import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../providers/isar_provider.dart';

class AddRewardDialog extends ConsumerStatefulWidget {
  final Reward? rewardToEdit;

  const AddRewardDialog({super.key, this.rewardToEdit});

  @override
  ConsumerState<AddRewardDialog> createState() => _AddRewardDialogState();
}

class _AddRewardDialogState extends ConsumerState<AddRewardDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _costController;
  bool _isLootBox = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.rewardToEdit?.title ?? '',
    );
    _costController = TextEditingController(
      text: widget.rewardToEdit?.cost.toString() ?? '50',
    );
    _isLootBox = widget.rewardToEdit?.isLootBox ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _costController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.rewardToEdit == null ? 'Nova Recompensa' : 'Editar Recompensa',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Nome do Item/Recompensa',
                  hintText: 'Ex: Café Especial, 1h de Jogo...',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Por favor, insira um nome.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _costController,
                decoration: const InputDecoration(
                  labelText: 'Custo (Coins)',
                  suffixText: '💰',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Insira o valor.';
                  }
                  if (int.tryParse(value) == null) {
                    return 'Valor inválido.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('É uma Loot Box?'),
                subtitle: const Text(
                  'Se ativado, o item será uma "caixa surpresa" (Conceito)',
                ),
                value: _isLootBox,
                onChanged: (val) => setState(() => _isLootBox = val),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(onPressed: _saveReward, child: const Text('Salvar')),
      ],
    );
  }

  Future<void> _saveReward() async {
    if (_formKey.currentState!.validate()) {
      final isar = ref.read(isarProvider);
      final cost = int.parse(_costController.text);

      await isar.writeTxn(() async {
        final reward = widget.rewardToEdit ?? Reward();
        reward.title = _titleController.text;
        reward.cost = cost;
        reward.isLootBox = _isLootBox;
        reward.icon = _isLootBox ? '🎁' : '🛍️'; // Simple default icon logic

        await isar.rewards.put(reward);
      });

      if (mounted) {
        Navigator.pop(context);
      }
    }
  }
}
