import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';

import '../providers/isar_provider.dart';
import '../providers/dungeon_provider.dart';
import 'package:isar/isar.dart';

class DungeonCreationScreen extends ConsumerStatefulWidget {
  const DungeonCreationScreen({super.key});

  @override
  ConsumerState<DungeonCreationScreen> createState() =>
      _DungeonCreationScreenState();
}

class _DungeonCreationScreenState extends ConsumerState<DungeonCreationScreen> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();

  List<Mission> _availableMissions = [];
  final Set<int> _selectedMissionIds = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAvailableMissions();
  }

  Future<void> _loadAvailableMissions() async {
    final isar = ref.read(isarProvider);
    // Find uncompleted missions that are NOT already in a dungeon (simplified check)
    // For now, list all uncompleted missions.

    final missions = await isar.missions
        .filter()
        .isCompletedEqualTo(false)
        .sortByRankDesc()
        .findAll();

    setState(() {
      _availableMissions = missions;
      _isLoading = false;
    });
  }

  void _toggleSelection(Mission mission) {
    setState(() {
      if (_selectedMissionIds.contains(mission.id)) {
        _selectedMissionIds.remove(mission.id);
      } else {
        _selectedMissionIds.add(mission.id);
      }
    });
  }

  Future<void> _createDungeon() async {
    if (_nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Dê um nome épico para sua Dungeon!")),
      );
      return;
    }
    if (_selectedMissionIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Selecione pelo menos uma missão (mob)!")),
      );
      return;
    }

    final selectedMissions = _availableMissions
        .where((m) => _selectedMissionIds.contains(m.id))
        .toList();

    await ref
        .read(dungeonNotifierProvider.notifier)
        .createDungeon(
          _nameController.text,
          _descController.text,
          selectedMissions,
        );

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Dungeon Criada! Selecione-a para entrar.")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("Criar Dungeon"),
        backgroundColor: Colors.transparent,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Header Input
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: "Nome da Raid / Dungeon",
                      hintText: "Ex: Limpeza de Sábado",
                      prefixIcon: Icon(Icons.castle, color: Colors.redAccent),
                      border: OutlineInputBorder(),
                    ),
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _descController,
                    decoration: const InputDecoration(
                      labelText: "Descrição (Opcional)",
                      prefixIcon: Icon(Icons.description, color: Colors.grey),
                      border: OutlineInputBorder(),
                    ),
                    style: const TextStyle(color: Colors.white),
                  ),

                  const SizedBox(height: 20),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Selecione os Mobs (Tarefas):",
                      style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Mission List
                  Expanded(
                    child: ListView.builder(
                      itemCount: _availableMissions.length,
                      itemBuilder: (context, index) {
                        final mission = _availableMissions[index];
                        final isSelected = _selectedMissionIds.contains(
                          mission.id,
                        );

                        return Card(
                          color: isSelected
                              ? Colors.redAccent.withOpacity(0.2)
                              : const Color(0xFF1E1E1E),
                          shape: RoundedRectangleBorder(
                            side: BorderSide(
                              color: isSelected
                                  ? Colors.redAccent
                                  : Colors.transparent,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: ListTile(
                            onTap: () => _toggleSelection(mission),
                            leading: Icon(
                              isSelected
                                  ? Icons.check_circle
                                  : Icons.circle_outlined,
                              color: isSelected
                                  ? Colors.redAccent
                                  : mission.rank.color,
                            ),
                            title: Text(
                              mission.title,
                              style: const TextStyle(color: Colors.white),
                            ),
                            subtitle: Text(
                              "Rank ${mission.rank.name} • +${mission.rank.baseXp} XP",
                              style: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 12,
                              ),
                            ),
                            trailing: isSelected
                                ? const Icon(
                                    Icons.lock,
                                    color: Colors.redAccent,
                                  )
                                : null,
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: _createDungeon,
                    icon: const Icon(Icons.add_circle, color: Colors.white),
                    label: const Text(
                      "FORJAR DUNGEON",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 40,
                        vertical: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
