import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../providers/isar_provider.dart';
import '../services/habit_service.dart';
import '../services/game_master_service.dart';

import 'predefined_habits_dialog.dart';

class HabitCreationScreen extends ConsumerStatefulWidget {
  final Habit? habitToEdit;
  const HabitCreationScreen({super.key, this.habitToEdit});

  @override
  ConsumerState<HabitCreationScreen> createState() =>
      _HabitCreationScreenState();
}

class _HabitCreationScreenState extends ConsumerState<HabitCreationScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  late TextEditingController _titleController;
  late TextEditingController _triggerController;
  bool _isConsultingOracle = false;

  // Estado
  HabitType _selectedType = HabitType.Build;
  int _frequency = 1;
  String _difficulty = 'Normal';
  MissionRank _selectedRank = MissionRank.E;
  bool _requiresProof = false;

  // Dias da Semana (Seg-Dom)
  List<bool> _selectedDays = List.filled(7, true);
  final List<String> _dayLabels = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];

  // NOVO: Lista de Missões Preparatórias (Setup Quests)
  final List<Map<String, dynamic>> _setupMissions = [];

  @override
  void initState() {
    super.initState();
    final h = widget.habitToEdit;
    _titleController = TextEditingController(text: h?.title ?? '');
    _triggerController = TextEditingController(text: h?.triggerText ?? '');
    if (h != null) {
      _selectedType = h.type;
      _frequency = h.frequencyPerDay;
      _difficulty = h.difficulty;
      _selectedRank = h.rank; // New field
      _requiresProof = h.requiresProof;
      if (h.weekDays.length == 7) {
        _selectedDays = List.from(h.weekDays);
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _triggerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.habitToEdit != null ? "Editar Protocolo" : "Novo Protocolo",
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.download, color: Colors.purpleAccent),
            tooltip: "Importar do Livro Ancestral",
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => PredefinedHabitsDialog(
                  onSelect: (template) {
                    setState(() {
                      _titleController.text = template.title;
                      // _descriptionController does not exist in this file, assume description goes to trigger or ignored?
                      // The template has description. The form has title and triggerText.
                      // Let's put description in triggerText for now or ignore.
                      // User might want it in title? "Title: Desc"
                      // Let's put it in triggerText (Gatilho).
                      _triggerController.text = template.description;
                      _selectedType = template.type;
                      _frequency = template.frequencyPerDay;
                      if (template.weekDays.length == 7) {
                        _selectedDays = List.from(template.weekDays);
                      }
                    });
                  },
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Título
              TextFormField(
                controller: _titleController,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                decoration: InputDecoration(
                  labelText: "Nome do Hábito",
                  hintText: "Ex: Academia, Leitura...",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(
                    Icons.flash_on,
                    color: Colors.purpleAccent,
                  ),
                  suffixIcon: IconButton(
                    icon: _isConsultingOracle
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.auto_awesome,
                            color: Colors.purpleAccent,
                          ),
                    onPressed: _consultTheOracle,
                    tooltip: "Gamificar com IA",
                  ),
                ),
                validator: (v) => v!.isEmpty ? "Obrigatório" : null,
              ),
              const SizedBox(height: 20),

              // 2. Tipo (Buff vs Maldição)
              Row(
                children: [
                  Expanded(
                    child: _buildTypeSelector(
                      "Construir Buff",
                      HabitType.Build,
                      Icons.arrow_upward,
                      Colors.greenAccent,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _buildTypeSelector(
                      "Quebrar Maldição",
                      HabitType.Quit,
                      Icons.block,
                      Colors.redAccent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 3. Dificuldade & XP (Rank)
              Text(
                "Rank da Missão (Dificuldade)",
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E1E),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.withOpacity(0.3)),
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
                      if (val != null) {
                        setState(() {
                          _selectedRank = val;
                          // Update difficult string just in case
                          if (val.index <= 1)
                            _difficulty = 'Fácil';
                          else if (val.index <= 3)
                            _difficulty = 'Normal';
                          else
                            _difficulty = 'Hardcore';
                        });
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // 4. Configuração Recorrente (Dias e Frequência)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E1E),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "📅 Configuração da Rotina",
                      style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 15),

                    // Frequência Diária
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Vezes por dia:"),
                        Row(
                          children: [
                            IconButton(
                              onPressed: () => setState(
                                () => _frequency = _frequency > 1
                                    ? _frequency - 1
                                    : 1,
                              ),
                              icon: const Icon(Icons.remove),
                            ),
                            Text(
                              "$_frequency",
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              onPressed: () => setState(() => _frequency++),
                              icon: const Icon(Icons.add),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Divider(color: Colors.grey),

                    // Dias da Semana
                    const Text("Dias Ativos:", style: TextStyle(fontSize: 12)),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(7, (index) {
                        final isSelected = _selectedDays[index];
                        return InkWell(
                          onTap: () => setState(
                            () => _selectedDays[index] = !isSelected,
                          ),
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: isSelected
                                ? Colors.purpleAccent
                                : Colors.black,
                            child: Text(
                              _dayLabels[index],
                              style: TextStyle(
                                color: isSelected ? Colors.black : Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),
              const Divider(thickness: 2, color: Colors.purpleAccent),
              const SizedBox(height: 10),

              // 5. MISSÕES DE PREPARAÇÃO (SETUP QUESTS)
              // Aqui entra a lógica "Parecida com Metas"
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "🛠️ Preparação (Setup)",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        "Missões únicas para facilitar o início",
                        style: TextStyle(fontSize: 12, color: Colors.grey[400]),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.add_circle,
                      color: Colors.cyanAccent,
                    ),
                    onPressed: _addSetupMissionDialog,
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (_setupMissions.isEmpty)
                Container(
                  padding: const EdgeInsets.all(10),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.withOpacity(0.3)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    "Nenhuma missão preparatória. (Ex: 'Comprar Tênis', 'Baixar App')",
                    style: TextStyle(
                      color: Colors.grey,
                      fontStyle: FontStyle.italic,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

              ..._setupMissions.map((quest) {
                return Card(
                  color: const Color(0xFF2C2C2C),
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    dense: true,
                    leading: const Icon(
                      Icons.build,
                      color: Colors.cyanAccent,
                      size: 20,
                    ),
                    title: Text(
                      quest['title'],
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      "Data: ${DateFormat('dd/MM').format(quest['date'])} • XP Bônus",
                    ),
                    trailing: IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: Colors.red,
                        size: 20,
                      ),
                      onPressed: () =>
                          setState(() => _setupMissions.remove(quest)),
                    ),
                  ),
                );
              }),

              // 6. Configurações Extras
              SwitchListTile(
                title: const Text(
                  "Exigir Comprovação?",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: const Text(
                  "Requer foto, áudio ou texto para completar.",
                  style: TextStyle(color: Colors.grey),
                ),
                activeColor: Colors.cyanAccent,
                value: _requiresProof,
                onChanged: (val) => setState(() => _requiresProof = val),
              ),

              const SizedBox(height: 20),

              // Gatilho
              TextFormField(
                controller: _triggerController,
                decoration: const InputDecoration(
                  labelText: "Gatilho (Quando fazer?)",
                  prefixIcon: Icon(Icons.link),
                ),
              ),

              const SizedBox(height: 30),

              // Botão Salvar
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton.icon(
                  onPressed: _saveHabit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFBB86FC),
                  ),
                  icon: const Icon(Icons.save_as, color: Colors.black),
                  label: Text(
                    widget.habitToEdit != null
                        ? "SALVAR ALTERAÇÕES"
                        : "INICIAR PROTOCOLO",
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // --- WIDGETS AUXILIARES E LÓGICA ---

  Widget _buildTypeSelector(
    String label,
    HabitType value,
    IconData icon,
    Color color,
  ) {
    final isSelected = _selectedType == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedType = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.2) : const Color(0xFF1E1E1E),
          border: Border.all(color: isSelected ? color : Colors.transparent),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? color : Colors.grey),
            Text(
              label,
              style: TextStyle(color: isSelected ? Colors.white : Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  // Dialog para adicionar Missão Preparatória
  void _addSetupMissionDialog() async {
    final titleCtrl = TextEditingController();
    DateTime selectedDate = DateTime.now(); // Padrão: Hoje

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Adicionar Preparação"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                labelText: "Tarefa (Ex: Comprar Garrafa)",
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              icon: const Icon(Icons.calendar_today, size: 16),
              label: const Text("Escolher Data"),
              onPressed: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime.now(),
                  lastDate: DateTime(2030),
                );
                if (date != null) selectedDate = date;
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            onPressed: () {
              if (titleCtrl.text.isNotEmpty) {
                setState(() {
                  _setupMissions.add({
                    'title': titleCtrl.text,
                    'date': DateUtils.dateOnly(selectedDate),
                  });
                });
                Navigator.pop(context);
              }
            },
            child: const Text("Adicionar"),
          ),
        ],
      ),
    );
  }

  // --- SALVAR TUDO ---
  void _saveHabit() async {
    if (!_formKey.currentState!.validate()) return;

    final isar = ref.read(isarProvider);

    // 1. Salva o Hábito Recorrente
    final newHabit = widget.habitToEdit ?? Habit();

    newHabit
      ..title = _titleController.text
      ..type = _selectedType
      ..frequencyPerDay = _frequency
      ..difficulty =
          _difficulty // Legacy
      ..rank = _selectedRank
      ..xpReward =
          _selectedRank.copperReward ~/
          5 // Base XP logic or fix
      ..hpPenalty = 20
      ..triggerText = _triggerController.text.isNotEmpty
          ? _triggerController.text
          : null
      ..requiresProof = _requiresProof
      ..weekDays = _selectedDays; // Salva os dias da semana

    await isar.writeTxn(() async {
      await isar.habits.put(newHabit);

      // 2. CRUCIAL: Salva as Missões de Preparação (Setup)
      // Elas são criadas IMEDIATAMENTE como missões soltas, linkadas ao hábito
      for (final setupQuest in _setupMissions) {
        final mission = Mission()
          ..title =
              "🛠️ Setup: ${setupQuest['title']}" // Sufixo para identificar
          ..date = setupQuest['date']
          ..isCompleted = false
          ..xpReward =
              5 // Setup geralmente é fácil, XP menor
          ..requiresProof = false;

        await isar.missions.put(mission);

        // Linka ao Hábito Pai
        mission.originHabit.value = newHabit;
        await mission.originHabit.save();
      }
    });

    // 3. Acorda o Game Master para gerar as recorrentes de HOJE (se houver)
    final habitService = HabitService(isar);
    await habitService.generateDailyMissions();

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Protocolo e missões de setup criados!')),
      );
    }
  }

  void _consultTheOracle() async {
    final text = _titleController.text;
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Digite o nome do hábito para o Oráculo analisar."),
        ),
      );
      return;
    }

    setState(() => _isConsultingOracle = true);

    try {
      final isar = ref.read(isarProvider);
      final gm = GameMasterService(isar);
      final plan = await gm.generateQuestLine(text);

      if (plan.isNotEmpty && mounted) {
        setState(() {
          // 1. Título e Gatilho
          if (plan['suggested_title'] != null)
            _titleController.text = plan['suggested_title'];
          if (plan['trigger'] != null)
            _triggerController.text = plan['trigger'];

          // 2. Setup Missions
          if (plan['setup_missions'] != null) {
            _setupMissions.clear();
            for (var m in (plan['setup_missions'] as List)) {
              _setupMissions.add({
                'title': m['title'],
                'date': DateTime.now(), // Default to today
              });
            }
          }

          // 3. Rank
          if (plan['rank'] != null) {
            try {
              _selectedRank = MissionRank.values.firstWhere(
                (e) => e.name == plan['rank'],
              );
              // Update difficulty string accordingly
              if (_selectedRank.index <= 1)
                _difficulty = 'Fácil';
              else if (_selectedRank.index <= 3)
                _difficulty = 'Normal';
              else
                _difficulty = 'Hardcore';
            } catch (e) {
              /* ignore */
            }
          }
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("🧙‍♂️ O Oráculo estruturou seu hábito!"),
            backgroundColor: Colors.deepPurple,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("O Oráculo está em silêncio...")),
      );
    } finally {
      if (mounted) setState(() => _isConsultingOracle = false);
    }
  }
}
