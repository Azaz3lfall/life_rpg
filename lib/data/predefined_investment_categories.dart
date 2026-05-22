class PredefinedInvestmentCategory {
  final String name;
  final String iconName;
  final String colorHex;

  const PredefinedInvestmentCategory({
    required this.name,
    required this.iconName,
    required this.colorHex,
  });
}

const List<PredefinedInvestmentCategory> predefinedInvestmentCategories = [
  PredefinedInvestmentCategory(
    name: 'CDB',
    iconName: 'account_balance',
    colorHex: '#2196F3',
  ),
  PredefinedInvestmentCategory(
    name: 'Poupança',
    iconName: 'savings',
    colorHex: '#4CAF50',
  ),
  PredefinedInvestmentCategory(
    name: 'Títulos Públicos',
    iconName: 'gavel',
    colorHex: '#FF9800',
  ),
  PredefinedInvestmentCategory(
    name: 'Ações',
    iconName: 'show_chart',
    colorHex: '#F44336',
  ),
  PredefinedInvestmentCategory(
    name: 'FIIs',
    iconName: 'apartment',
    colorHex: '#9C27B0',
  ),
  PredefinedInvestmentCategory(
    name: 'Tesouro Direto',
    iconName: 'account_balance_wallet',
    colorHex: '#00BCD4',
  ),
  PredefinedInvestmentCategory(
    name: 'Criptomoedas',
    iconName: 'currency_bitcoin',
    colorHex: '#FFC107',
  ),
  PredefinedInvestmentCategory(
    name: 'Previdência',
    iconName: 'lock',
    colorHex: '#607D8B',
  ),
];
