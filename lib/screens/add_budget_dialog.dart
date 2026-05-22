import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:flutter_colorpicker/flutter_colorpicker.dart'; // Se tiver package, senao usar fixo
import '../providers/financial_provider.dart';
import '../data/predefined_categories.dart';

class AddBudgetDialog extends ConsumerStatefulWidget {
  const AddBudgetDialog({super.key});

  @override
  ConsumerState<AddBudgetDialog> createState() => _AddBudgetDialogState();
}

class _AddBudgetDialogState extends ConsumerState<AddBudgetDialog> {
  final _tagController = TextEditingController();
  final _limitController = TextEditingController();
  Color _selectedColor = Colors.blue;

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

  void _selectPredefinedCategory(PredefinedCategory category) {
    setState(() {
      _tagController.text = category.name;
      _selectedColor = Color(
        int.parse(category.colorHex.replaceFirst('#', '0xFF')),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(budgetCategoryProvider);

    return AlertDialog(
      title: const Text('Novo Orçamento'),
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
                final availableCategories = predefinedCategories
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
              controller: _tagController,
              decoration: const InputDecoration(
                labelText: 'Categoria (Tag)',
                hintText: 'Ex: Mercado',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _limitController,
              decoration: const InputDecoration(
                labelText: 'Limite Mensal (R\$)',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 20),
            const Text('Cor da Categoria:'),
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
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () {
            final limit =
                double.tryParse(_limitController.text.replaceAll(',', '.')) ??
                0.0;
            if (_tagController.text.isNotEmpty && limit > 0) {
              // Convert color back to hex string #RRGGBB
              final hex =
                  '#${_selectedColor.value.toRadixString(16).substring(2).toUpperCase()}';

              // Buscar ícone da categoria pré-definida se existir
              String iconName = 'category';
              final predefined = predefinedCategories.firstWhere(
                (c) => c.name.toLowerCase() ==
                    _tagController.text.toLowerCase(),
                orElse: () => const PredefinedCategory(
                  name: '',
                  iconName: 'category',
                  colorHex: '#000000',
                ),
              );
              if (predefined.name.isNotEmpty) {
                iconName = predefined.iconName;
              }

              ref
                  .read(budgetCategoryControllerProvider.notifier)
                  .addCategory(
                    name: _tagController.text,
                    budgetLimit: limit,
                    colorHex: hex,
                    iconName: iconName,
                  );
              Navigator.pop(context);
            }
          },
          child: const Text('Salvar'),
        ),
      ],
    );
  }

  IconData _getIconData(String iconName) {
    switch (iconName) {
      case 'home':
        return Icons.home;
      case 'water_drop':
        return Icons.water_drop;
      case 'lightbulb':
        return Icons.lightbulb;
      case 'local_fire_department':
        return Icons.local_fire_department;
      case 'wifi':
        return Icons.wifi;
      case 'restaurant':
        return Icons.restaurant;
      case 'directions_car':
        return Icons.directions_car;
      case 'local_hospital':
        return Icons.local_hospital;
      case 'school':
        return Icons.school;
      case 'sports_esports':
        return Icons.sports_esports;
      default:
        return Icons.category;
    }
  }
}
