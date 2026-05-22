class PredefinedCategory {
  final String name;
  final String iconName;
  final String colorHex;

  const PredefinedCategory({
    required this.name,
    required this.iconName,
    required this.colorHex,
  });
}

const List<PredefinedCategory> predefinedCategories = [
  PredefinedCategory(
    name: 'Moradia',
    iconName: 'home',
    colorHex: '#FF6B6B',
  ),
  PredefinedCategory(
    name: 'Água',
    iconName: 'water_drop',
    colorHex: '#4ECDC4',
  ),
  PredefinedCategory(
    name: 'Luz',
    iconName: 'lightbulb',
    colorHex: '#FFE66D',
  ),
  PredefinedCategory(
    name: 'Gás',
    iconName: 'local_fire_department',
    colorHex: '#FF6B6B',
  ),
  PredefinedCategory(
    name: 'Internet',
    iconName: 'wifi',
    colorHex: '#95E1D3',
  ),
  PredefinedCategory(
    name: 'Alimentação',
    iconName: 'restaurant',
    colorHex: '#F38181',
  ),
  PredefinedCategory(
    name: 'Transporte',
    iconName: 'directions_car',
    colorHex: '#AA96DA',
  ),
  PredefinedCategory(
    name: 'Saúde',
    iconName: 'local_hospital',
    colorHex: '#FCBAD3',
  ),
  PredefinedCategory(
    name: 'Educação',
    iconName: 'school',
    colorHex: '#A8E6CF',
  ),
  PredefinedCategory(
    name: 'Lazer',
    iconName: 'sports_esports',
    colorHex: '#FFD93D',
  ),
];
