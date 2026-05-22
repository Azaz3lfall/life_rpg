import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/habit_service.dart';
import '../providers/isar_provider.dart';
import '../services/game_master_service.dart';

class GoalCreationScreen extends ConsumerStatefulWidget {
  const GoalCreationScreen({super.key});

  @override
  ConsumerState<GoalCreationScreen> createState() => _GoalCreationScreenState();
}

class _GoalCreationScreenState extends ConsumerState<GoalCreationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _valueController = TextEditingController(text: "100"); // Ex: 100%
  bool _isConsultingOracle = false;

  // Lista temporária de Sub-Missões (passos para completar a meta)
  final List<Map<String, dynamic>> _subQuests = [];

  // Lista temporária de Hábitos Relacionados
  final List<Map<String, dynamic>> _pendingHabits = [];

  DateTime _deadline = DateTime.now().add(const Duration(days: 30));
  MissionRank _selectedRank = MissionRank.A; // Default to 'A' for Main Quests

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Nova Main Quest")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Título da Meta
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: "Objetivo Épico (Ex: Viagem França)",
                  prefixIcon: const Icon(Icons.flag, color: Colors.amber),
                  border: const OutlineInputBorder(),
                  // BOTÃO DO GM AQUI 🧙‍♂️
                  suffixIcon: IconButton(
                    icon: _isConsultingOracle
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome, color: Colors.amber),
                    tooltip: "Pedir Estratégia ao GM",
                    onPressed: _consultTheOracle,
                  ),
                ),
                validator: (v) => v!.isEmpty ? "Defina sua meta!" : null,
              ),
              const SizedBox(height: 20),

              // 2. Data Limite e Rank
              Row(
                children: [
                  Expanded(
                    child: ListTile(
                      title: const Text("Prazo Final"),
                      subtitle: Text(
                        DateFormat('dd/MM/yyyy').format(_deadline),
                      ),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: _pickDate,
                      tileColor: Colors.grey[900],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 120, // Reduced width for compact look
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey[900],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<MissionRank>(
                        value: _selectedRank,
                        isExpanded: true,
                        dropdownColor: const Color(0xFF2C2C2C),
                        items: MissionRank.values.map((rank) {
                          return DropdownMenuItem(
                            value: rank,
                            child: Row(
                              children: [
                                Image.asset(
                                  rank.badgeImagePath,
                                  width: 20,
                                  height: 20,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  rank.name, // Use name for compactness
                                  style: TextStyle(
                                    color: rank.color,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedRank = val);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              const Divider(color: Colors.grey),

              // 3. SUB-QUESTS (O Pulo do Gato 🐱)
              // Aqui você define as missões únicas que essa meta vai gerar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Plano de Ação (Missões)",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.purpleAccent,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.add_circle,
                      color: Colors.greenAccent,
                    ),
                    onPressed:
                        _addSubQuestDialog, // Abre dialog para adicionar missão
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Lista visual das missões que serão criadas
              if (_subQuests.isEmpty)
                const Text(
                  "Nenhuma missão definida. Adicione passos para alcançar sua meta!",
                  style: TextStyle(color: Colors.grey),
                ),

              ..._subQuests.map((quest) {
                return Card(
                  color: Colors.grey[900],
                  child: ListTile(
                    leading: const Icon(
                      Icons.check_box_outline_blank,
                      color: Colors.grey,
                    ),
                    title: Text(quest['title']),
                    subtitle: Text(
                      "Agendado para: ${DateFormat('dd/MM').format(quest['date'])}",
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => setState(() => _subQuests.remove(quest)),
                    ),
                  ),
                );
              }),

              const SizedBox(height: 30),
              const Divider(color: Colors.grey),

              // 4. HÁBITOS RELACIONADOS (New Feature)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Hábitos Necessários",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.cyanAccent,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.repeat, color: Colors.cyanAccent),
                    onPressed: _addPendingHabitDialog,
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (_pendingHabits.isEmpty)
                const Text(
                  "Nenhum hábito vinculado. (Ex: Estudar Francês todo dia)",
                  style: TextStyle(color: Colors.grey),
                ),

              ..._pendingHabits.map((habit) {
                return Card(
                  color: Colors.grey[900],
                  child: ListTile(
                    leading: const Icon(Icons.repeat, color: Colors.cyanAccent),
                    title: Text(habit['title']),
                    subtitle: Text(
                      "Rank: ${(habit['rank'] as MissionRank).name}",
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () =>
                          setState(() => _pendingHabits.remove(habit)),
                    ),
                  ),
                );
              }),

              const SizedBox(height: 40),

              // SALVAR
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _saveGoal,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber,
                  ),
                  child: const Text(
                    "INICIAR CAMPANHA",
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Dialog para adicionar uma Sub-Quest na lista
  void _addSubQuestDialog() async {
    final titleCtrl = TextEditingController();
    DateTime selectedDate = DateTime.now();
    MissionRank subQuestRank = MissionRank.C; // Default to mid-tier

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          // Use StatefulBuilder to update dialog state
          return AlertDialog(
            title: const Text("Adicionar Passo"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: "O que fazer? (Ex: Tirar Passaporte)",
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            firstDate: DateTime.now(),
                            lastDate: DateTime(2030),
                          );
                          if (date != null) selectedDate = date;
                        },
                        child: const Text("Escolher Data"),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButton<MissionRank>(
                  value: subQuestRank,
                  isExpanded: true,
                  dropdownColor: const Color(0xFF2C2C2C),
                  items: MissionRank.values.map((rank) {
                    return DropdownMenuItem(
                      value: rank,
                      child: Row(
                        children: [
                          Image.asset(
                            rank.badgeImagePath,
                            width: 24,
                            height: 24,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            rank.label,
                            style: TextStyle(
                              color: rank.color,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setStateDialog(() => subQuestRank = val);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancelar"),
              ),
              TextButton(
                onPressed: () {
                  if (titleCtrl.text.isNotEmpty) {
                    setState(() {
                      // Update main screen state
                      _subQuests.add({
                        'title': titleCtrl.text,
                        'date': selectedDate,
                        'rank': subQuestRank,
                      });
                    });
                    Navigator.pop(context);
                  }
                },
                child: const Text("Adicionar"),
              ),
            ],
          );
        },
      ),
    );
  }

  // Dialog para adicionar um Hábito Pendente
  void _addPendingHabitDialog() async {
    final titleCtrl = TextEditingController();
    MissionRank habitRank = MissionRank.C;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: const Text("Novo Hábito Relacionado"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: "Hábito (Ex: Estudar Francês)",
                    hintText: "Será criado com frequência diária padrão (1x)",
                  ),
                ),
                const SizedBox(height: 20),
                DropdownButton<MissionRank>(
                  value: habitRank,
                  isExpanded: true,
                  dropdownColor: const Color(0xFF2C2C2C),
                  items: MissionRank.values.map((rank) {
                    return DropdownMenuItem(
                      value: rank,
                      child: Row(
                        children: [
                          Image.asset(
                            rank.badgeImagePath,
                            width: 24,
                            height: 24,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            rank.label,
                            style: TextStyle(
                              color: rank.color,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setStateDialog(() => habitRank = val);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancelar"),
              ),
              TextButton(
                onPressed: () {
                  if (titleCtrl.text.isNotEmpty) {
                    setState(() {
                      _pendingHabits.add({
                        'title': titleCtrl.text,
                        'rank': habitRank,
                      });
                    });
                    Navigator.pop(context);
                  }
                },
                child: const Text("Adicionar"),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime.now(),
      lastDate: DateTime(2035),
    );
    if (picked != null) setState(() => _deadline = picked);
  }

  void _consultTheOracle() async {
    final text = _titleController.text;
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("O Oráculo precisa de um tema (Ex: 'Comprar Carro')."),
        ),
      );
      return;
    }

    setState(() => _isConsultingOracle = true);

    try {
      final isar = ref.read(isarProvider);
      final gm = GameMasterService(isar);

      // Pede o plano
      final plan = await gm.generateGoalPlan(text);

      if (plan.isNotEmpty && mounted) {
        setState(() {
          // 1. Título Épico
          _titleController.text = plan['suggested_title'] ?? text;

          // 2. Data Limite (Calculada)
          final totalDays = plan['estimated_days_total'] as int? ?? 30;
          _deadline = DateTime.now().add(Duration(days: totalDays));

          // 3. Sub-Quests (Passos)
          _subQuests.clear(); // Limpa as manuais se houver
          final steps = plan['steps'] as List;

          for (var step in steps) {
            final daysFromNow = step['days_from_now'] as int;
            // Cria a data real baseada no offset sugerido
            final questDate = DateTime.now().add(Duration(days: daysFromNow));

            MissionRank rank = MissionRank.C;
            if (step['rank'] != null) {
              // Simple text to Rank parsing
              try {
                rank = MissionRank.values.firstWhere(
                  (e) => e.name == step['rank'],
                );
              } catch (e) {
                // Fallback
              }
            }

            _subQuests.add({
              'title': step['title'],
              'date': questDate,
              'rank': rank,
            });
          }
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("🗺️ Mapa da Quest gerado! Confira as datas."),
            backgroundColor: Colors.amber,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Falha na comunicação mágica.")),
      );
    } finally {
      if (mounted) setState(() => _isConsultingOracle = false);
    }
  }

  // Lógica Final de Salvar
  void _saveGoal() async {
    if (!_formKey.currentState!.validate()) return;

    final isar = ref.read(isarProvider);

    // 1. Cria a Meta (Goal)
    final newGoal = Goal()
      ..title = _titleController.text
      ..targetValue = double.tryParse(_valueController.text) ?? 100
      ..deadline = _deadline
      ..rank = _selectedRank;

    await isar.writeTxn(() async {
      await isar.goals.put(newGoal);

      // 2. CRUCIAL: Gera as Missões Únicas (Sub-Quests)
      // Essas missões não são recorrentes, elas têm data fixa.
      for (final questData in _subQuests) {
        final newMission = Mission()
          ..title = questData['title']
          ..date =
              DateUtils.dateOnly(
                questData['date'],
              ) // FIX: Remove time component
          ..isCompleted = false
          ..xpReward =
              (questData['rank'] as MissionRank).copperReward ~/
              2 // Reward baseada no Rank
          ..rank = questData['rank']
          ..requiresProof = true; // Geralmente metas exigem prova

        await isar.missions.put(newMission);

        // Linka a missão com a Meta
        newMission.originGoal.value = newGoal;
        await newMission.originGoal.save();
      }

      // 3. NOVO: Cria os Hábitos Relacionados
      for (final habitData in _pendingHabits) {
        final newHabit = Habit()
          ..title = habitData['title']
          ..type = HabitType
              .Build // Default to constructive
          ..frequencyPerDay = 1
          ..rank = habitData['rank']
          ..xpReward = (habitData['rank'] as MissionRank).copperReward ~/ 5
          ..hpPenalty = 20
          ..weekDays =
              List.filled(7, true) // Everyday by default
          ..difficulty = 'Normal'; // Legacy

        await isar.habits.put(newHabit);

        // Linka ao Goal
        newHabit.goal.value = newGoal;
        await newHabit.goal.save();
      }
    });

    // 4. Acorda o Game Master para gerar missões dos novos hábitos hoje
    final habitService = HabitService(isar);
    await habitService.generateDailyMissions();

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Campanha iniciada! Missões e Hábitos criados.'),
        ),
      );
    }
  }
}
