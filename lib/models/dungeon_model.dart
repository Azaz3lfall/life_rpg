import 'package:isar/isar.dart';
import 'models.dart';

part 'dungeon_model.g.dart';

@collection
class Dungeon {
  Id id = Isar.autoIncrement;

  late String name;
  String? description;

  // Missions linked to this dungeon
  final missions = IsarLinks<Mission>();

  // Status
  bool isCompleted = false;
  bool isActive = false; // "Inside" the dungeon (Focus Mode)

  DateTime? createdAt;
  DateTime? completedAt;

  // Rewards (Simple storage for now)
  int xpReward = 0;
  int copperReward = 0;
}
