import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/financial_provider.dart';
import '../models/models.dart';

class AutomationRulesDialog extends ConsumerStatefulWidget {
  const AutomationRulesDialog({super.key});

  @override
  ConsumerState<AutomationRulesDialog> createState() =>
      _AutomationRulesDialogState();
}

class _AutomationRulesDialogState extends ConsumerState<AutomationRulesDialog> {
  final _keywordController = TextEditingController();
  BudgetCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final rulesAsync = ref.watch(autoTagRuleProvider);
    final categoriesAsync = ref.watch(budgetCategoryProvider);

    return AlertDialog(
      title: const Text(
        'Regras de Automação',
        style: TextStyle(color: Colors.white),
      ),
      backgroundColor: const Color(0xFF1E1E1E),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // List existing rules
            Expanded(
              child: rulesAsync.when(
                data: (rules) {
                  if (rules.isEmpty)
                    return const Center(
                      child: Text(
                        "Nenhuma regra definida.",
                        style: TextStyle(color: Colors.grey),
                      ),
                    );
                  return ListView.builder(
                    itemCount: rules.length,
                    itemBuilder: (context, index) {
                      final rule = rules[index];
                      return ListTile(
                        leading: const Icon(
                          Icons.rule,
                          color: Colors.purpleAccent,
                        ),
                        title: Text(
                          '"${rule.keyword}"',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          '→ ${rule.targetCategory.value?.name ?? "Carregando..."}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete,
                            color: Colors.redAccent,
                          ),
                          onPressed: () {
                            ref
                                .read(autoTagRuleControllerProvider.notifier)
                                .deleteRule(rule.id);
                          },
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, s) =>
                    Text('Erro: $e', style: const TextStyle(color: Colors.red)),
              ),
            ),
            const Divider(color: Colors.grey),
            // Add new rule form
            TextField(
              controller: _keywordController,
              decoration: const InputDecoration(
                labelText: 'Palavra-chave (ex: Uber, Netflix)',
                labelStyle: TextStyle(color: Colors.grey),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.grey),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.purpleAccent),
                ),
              ),
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 10),

            // Dropdown for categories
            categoriesAsync.when(
              data: (categories) {
                if (categories.isEmpty) {
                  return const Text(
                    "Crie categorias primeiro!",
                    style: TextStyle(color: Colors.orange),
                  );
                }
                return DropdownButtonFormField<BudgetCategory>(
                  value: _selectedCategory,
                  dropdownColor: const Color(0xFF2C2C2C),
                  decoration: const InputDecoration(
                    labelText: 'Categoria Destino',
                    labelStyle: TextStyle(color: Colors.grey),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.grey),
                    ),
                  ),
                  style: const TextStyle(color: Colors.white),
                  items: categories.map((cat) {
                    return DropdownMenuItem(
                      value: cat,
                      child: Row(
                        children: [
                          Icon(
                            // Tenta mapear o nome do ícone para IconData, ou usa padrão
                            IconData(
                              int.tryParse(cat.iconName) ??
                                  Icons.category.codePoint,
                              fontFamily: 'MaterialIcons',
                            ),
                            color: Color(
                              int.parse(cat.colorHex.replaceFirst('#', '0xFF')),
                            ),
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Text(cat.name),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedCategory = val;
                    });
                  },
                );
              },
              loading: () => const LinearProgressIndicator(),
              error: (e, s) => const Text("Erro ao carregar categorias"),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fechar', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
          onPressed: () async {
            if (_keywordController.text.isNotEmpty &&
                _selectedCategory != null) {
              await ref
                  .read(autoTagRuleControllerProvider.notifier)
                  .addRule(_keywordController.text, _selectedCategory!);

              if (context.mounted) {
                _keywordController.clear();
                setState(() {
                  // Optional: Keep logic simple
                  // _selectedCategory = null; // Keep category or clear? Let's keep it for multi-add
                });
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text("Regra criada!")));
              }
            }
          },
          child: const Text('Adicionar', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}
