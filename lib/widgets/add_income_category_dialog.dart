import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/financial_provider.dart';
import '../data/predefined_income_categories.dart';

class AddIncomeCategoryDialog extends ConsumerStatefulWidget {
  const AddIncomeCategoryDialog({super.key});

  @override
  ConsumerState<AddIncomeCategoryDialog> createState() => _AddIncomeCategoryDialogState();
}

class _AddIncomeCategoryDialogState extends ConsumerState<AddIncomeCategoryDialog> {
  final _nameController = TextEditingController();
  Color _selectedColor = Colors.green;

  final List<Color> _colors = [
    Colors.red,
    Colors.pink,
    Colors.purple,
    Colors.deepPurple,
    Colors.indigo,
    Colors.blue,
    Colors.lightBlue,
    Colors.cyan,
    Colors.teal,
    Colors.green,
    Colors.lightGreen,
    Colors.lime,
    Colors.yellow,
    Colors.amber,
    Colors.orange,
    Colors.deepOrange,
    Colors.brown,
    Colors.grey,
    Colors.blueGrey,
  ];

  void _selectPredefinedCategory(PredefinedIncomeCategory category) {
    setState(() {
      _nameController.text = category.name;
      _selectedColor = Color(
        int.parse(category.colorHex.replaceFirst('#', '0xFF')),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(incomeCategoryProvider);

    return AlertDialog(
      backgroundColor: const Color(0xFF1E1E1E),
      title: const Text(
        'Nova Categoria de Receita',
        style: TextStyle(color: Colors.white),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Categorias Sugeridas
            categoriesAsync.when(
              data: (existingCategories) {
                final existingNames = existingCategories
                    .map((c) => c.name.toLowerCase())
                    .toSet();
                final availableCategories = predefinedIncomeCategories
                    .where((c) => !existingNames.contains(c.name.toLowerCase()))
                    .toList();

                if (availableCategories.isEmpty) {
                  return const SizedBox.shrink();
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Categorias Sugeridas',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: availableCategories.map((category) {
                        final color = Color(
                          int.parse(
                            category.colorHex.replaceFirst('#', '0xFF'),
                          ),
                        );

                        return GestureDetector(
                          onTap: () => _selectPredefinedCategory(category),
                          child: Container(
                            width: 80,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: color.withOpacity(0.3),
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _getIconData(category.iconName),
                                  color: color,
                                  size: 24,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  category.name,
                                  style: TextStyle(
                                    color: color,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 16),
                  ],
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            TextField(
              controller: _nameController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Nome da Categoria',
                labelStyle: TextStyle(color: Colors.grey),
                hintText: 'Ex: Salário',
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Cor da Categoria:',
              style: TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _colors.map((color) {
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedColor = color;
                    });
                  },
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: _selectedColor == color
                          ? Border.all(color: Colors.white, width: 3)
                          : null,
                    ),
                  ),
                );
              }).toList(),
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
            if (_nameController.text.isNotEmpty) {
              final hex =
                  '#${_selectedColor.value.toRadixString(16).substring(2).toUpperCase()}';

              String iconName = 'account_balance_wallet';
              final predefined = predefinedIncomeCategories.firstWhere(
                (c) => c.name.toLowerCase() == _nameController.text.toLowerCase(),
                orElse: () => const PredefinedIncomeCategory(
                  name: '',
                  iconName: 'account_balance_wallet',
                  colorHex: '#000000',
                ),
              );
              if (predefined.name.isNotEmpty) {
                iconName = predefined.iconName;
              }

              ref
                  .read(incomeCategoryControllerProvider.notifier)
                  .addCategory(
                    name: _nameController.text,
                    colorHex: hex,
                    iconName: iconName,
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
    );
  }

  IconData _getIconData(String iconName) {
    switch (iconName) {
      case 'work':
        return Icons.work;
      case 'attach_money':
        return Icons.attach_money;
      case 'code':
        return Icons.code;
      case 'home':
        return Icons.home;
      case 'trending_up':
        return Icons.trending_up;
      case 'more_horiz':
        return Icons.more_horiz;
      default:
        return Icons.account_balance_wallet;
    }
  }
}
