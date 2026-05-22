import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../providers/isar_provider.dart';
import 'package:isar/isar.dart';
import '../services/game_master_service.dart';

class AddMissionDialog extends ConsumerStatefulWidget {
  final Mission? missionToEdit;

  const AddMissionDialog({super.key, this.missionToEdit});

  @override
  ConsumerState<AddMissionDialog> createState() => _AddMissionDialogState();
}

class _AddMissionDialogState extends ConsumerState<AddMissionDialog> {
  late TextEditingController _titleController;
  late MissionRank _selectedRank;
  late bool _isDailyBoss;
  DateTime? _expiryDate;
  bool _isConsultingOracle = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.missionToEdit?.title ?? '',
    );
    _selectedRank = widget.missionToEdit?.rank ?? MissionRank.C;
    _isDailyBoss = widget.missionToEdit?.isDailyBoss ?? false;
    _expiryDate = widget.missionToEdit?.expiryDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Calculate Reward Preview
    int xp = 5;
    switch (_selectedRank) {
      case MissionRank.E:
        xp = 5;
        break;
      case MissionRank.D:
        xp = 10;
        break;
      case MissionRank.C:
        xp = 25;
        break;
      case MissionRank.B:
        xp = 50;
        break;
      case MissionRank.A:
        xp = 100;
        break;
      case MissionRank.S:
        xp = 500;
        break;
      case MissionRank.SS:
        xp = 10000;
        break;
    }
    int copper = _selectedRank.copperReward;

    if (_isDailyBoss) {
      xp *= 2;
      copper *= 2;
    }

    return AlertDialog(
      backgroundColor: const Color(0xFF1E1E1E),
      title: Text(
        widget.missionToEdit == null ? "Nova Missão" : "Editar Missão",
        style: const TextStyle(color: Colors.white),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Título
            TextField(
              controller: _titleController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Ex: Matar Goblin (Lavar Louça)",
                hintStyle: const TextStyle(color: Colors.grey),
                prefixIcon: const Icon(
                  Icons.assignment_late,
                  color: Colors.purpleAccent,
                ),
                enabledBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.grey),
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
                  tooltip: "Gamificar Missão",
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Expiry Date Picker (Data Limite)
            Row(
              children: [
                const Icon(Icons.calendar_today, color: Colors.grey, size: 16),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: context,
                      initialDate:
                          _expiryDate ?? now.add(const Duration(days: 1)),
                      firstDate: now,
                      lastDate: now.add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      setState(() => _expiryDate = picked);
                    }
                  },
                  child: Text(
                    _expiryDate == null
                        ? "Definir Data Limite (Opcional)"
                        : "Expira em: ${_expiryDate!.day}/${_expiryDate!.month}",
                    style: TextStyle(
                      color: _expiryDate == null
                          ? Colors.white54
                          : Colors.purpleAccent,
                    ),
                  ),
                ),
                if (_expiryDate != null)
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.red, size: 16),
                    onPressed: () => setState(() => _expiryDate = null),
                  ),
              ],
            ),
            const SizedBox(height: 20),

            // RANK SELECTOR
            const Text(
              "Nível de Ameaça (Rank):",
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MissionRank.values.map((rank) {
                final isSelected = _selectedRank == rank;
                return ChoiceChip(
                  label: Text(
                    rank.name,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isSelected ? Colors.black : rank.color,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: rank.color,
                  backgroundColor: Colors.grey[900],
                  onSelected: (val) => setState(() {
                    _selectedRank = rank;
                    // Auto-disable boss if rank is low? Optional logic.
                    if (rank.index < MissionRank.C.index) {
                      _isDailyBoss = false;
                    }
                  }),
                );
              }).toList(),
            ),

            const SizedBox(height: 10),
            Text(
              _selectedRank.label,
              style: TextStyle(
                color: _selectedRank.color,
                fontStyle: FontStyle.italic,
              ),
            ),

            const SizedBox(height: 20),

            // DAILY BOSS TOGGLE
            // Only available for Rank C+ (Orcs and above) to avoid trivial bosses
            if (_selectedRank.index >= MissionRank.C.index)
              Container(
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.red.withOpacity(0.3)),
                ),
                child: SwitchListTile(
                  title: const Text(
                    "Chefe Diário (Eat That Frog) 🐸",
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: const Text(
                    "Recompensa Dobrada! Destaque na lista.",
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  value: _isDailyBoss,
                  activeColor: Colors.red,
                  onChanged: (val) => setState(() => _isDailyBoss = val),
                ),
              ),

            const SizedBox(height: 20),

            // PREVIEW REWARDS
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      const Text(
                        "XP",
                        style: TextStyle(color: Colors.purpleAccent),
                      ),
                      Text(
                        "+$xp",
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      const Text(
                        "Moedas",
                        style: TextStyle(color: Colors.amber),
                      ),
                      Text(
                        "+$copper",
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancelar", style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: _selectedRank.color),
          onPressed: () async {
            if (_titleController.text.isEmpty) return;

            final isar = ref.read(isarProvider);

            await isar.writeTxn(() async {
              Mission mission;
              if (widget.missionToEdit != null) {
                // Fetch fresh to avoid stale data (and accidental completion toggle)
                final fresh = await isar.missions.get(widget.missionToEdit!.id);
                mission = fresh ?? widget.missionToEdit!;
              } else {
                mission = Mission();
                mission.date = DateUtils.dateOnly(DateTime.now());
                mission.isCompleted = false;
              }

              mission
                ..title = _titleController.text
                ..rank = _selectedRank
                ..isDailyBoss = _isDailyBoss
                ..expiryDate = _expiryDate
                ..xpReward = xp; // Save calculated XP

              // --- DYNAMIC BOSS LOGIC (King of the Hill) ---
              // Regra: "Sempre que adicionar uma missão de maior rank, ela vira Boss"
              // (Desde que o Boss atual não esteja morto)
              final today = mission.date;
              final bosses = await isar.missions
                  .filter()
                  .dateEqualTo(today)
                  .isDailyBossEqualTo(true)
                  .findAll();

              final currentBoss = bosses.isNotEmpty ? bosses.first : null;

              if (mission.isDailyBoss) {
                // Caso 1: Usuário forçou ser Boss manualmente.
                // Devemos rebaixar quem era Boss antes (Se houver outro)
                if (currentBoss != null && currentBoss.id != mission.id) {
                  currentBoss.isDailyBoss = false;
                  await isar.missions.put(currentBoss);
                }
              } else {
                // Caso 2: Não foi marcado manualmente. Vamos ver se merece ser Boss.
                if (currentBoss == null) {
                  // Vaga aberta! Se for digna (Rank C+), assume.
                  if (mission.rank.index >= MissionRank.C.index) {
                    mission.isDailyBoss = true;
                  }
                } else {
                  // Tem Boss (vivo ou morto). O novo é mais forte?
                  // Se o Boss atual já morreu, o novo assume se for mais forte.
                  if (mission.rank.index > currentBoss.rank.index) {
                    // O Rei está morto (ou vivo e fraco), vida longa ao novo Rei!
                    currentBoss.isDailyBoss = false;
                    mission.isDailyBoss = true;
                    await isar.missions.put(currentBoss);
                  }
                }
              }

              await isar.missions.put(mission);
            });

            if (mounted) Navigator.pop(context);
          },
          child: Text(
            widget.missionToEdit == null ? "Lançar Quest" : "Salvar",
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  void _consultTheOracle() async {
    final text = _titleController.text;
    if (text.isEmpty) return;

    setState(() => _isConsultingOracle = true);

    try {
      final isar = ref.read(isarProvider);
      final gm = GameMasterService(isar);
      final plan = await gm.generateMissionPlan(text);

      if (plan.isNotEmpty && mounted) {
        setState(() {
          if (plan['suggested_title'] != null)
            _titleController.text = plan['suggested_title'];
          if (plan['is_boss'] == true) _isDailyBoss = true;

          if (plan['rank'] != null) {
            try {
              _selectedRank = MissionRank.values.firstWhere(
                (e) => e.name == plan['rank'],
              );
            } catch (e) {}
          }
        });
      }
    } catch (e) {
      // Silent error
    } finally {
      if (mounted) setState(() => _isConsultingOracle = false);
    }
  }
}
