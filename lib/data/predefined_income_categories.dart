class PredefinedIncomeCategory {
  final String name;
  final String iconName;
  final String colorHex;

  const PredefinedIncomeCategory({
    required this.name,
    required this.iconName,
    required this.colorHex,
  });
}

const List<PredefinedIncomeCategory> predefinedIncomeCategories = [
  PredefinedIncomeCategory(
    name: 'Salário',
    iconName: 'work',
    colorHex: '#4CAF50',
  ),
  PredefinedIncomeCategory(
    name: 'Renda Extra',
    iconName: 'attach_money',
    colorHex: '#FF9800',
  ),
  PredefinedIncomeCategory(
    name: 'Freelance',
    iconName: 'code',
    colorHex: '#9C27B0',
  ),
  PredefinedIncomeCategory(
    name: 'Aluguel Recebido',
    iconName: 'home',
    colorHex: '#3F51B5',
  ),
  PredefinedIncomeCategory(
    name: 'Dividendos',
    iconName: 'trending_up',
    colorHex: '#00BCD4',
  ),
  PredefinedIncomeCategory(
    name: 'Outros',
    iconName: 'more_horiz',
    colorHex: '#9E9E9E',
  ),
];
