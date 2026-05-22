import 'package:isar/isar.dart';

part 'item_model.g.dart';

enum ItemRarity {
  common, // Cinza
  uncommon, // Verde
  rare, // Azul
  epic, // Roxo
  legendary, // Laranja
  mythic, // Vermelho/Glitch
}

@collection
class Item {
  Id id = Isar.autoIncrement;

  late String name; // Ex: "Token de Slime"
  late String icon; // Emoji ou Path
  String? description; // "Uma gosma pegajosa."

  @enumerated
  ItemRarity rarity = ItemRarity.common;

  int quantity = 1;

  bool isSellable = true;
  int sellValue = 0; // Valor em Cobre

  // Stats bônus (futuro)
  // double bonusStrength = 0;
}
