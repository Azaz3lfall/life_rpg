import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/isar_provider.dart';
import '../services/game_master_service.dart';
import '../providers/routine_provider.dart';

class RoutineCreationScreen extends ConsumerStatefulWidget {
  const RoutineCreationScreen({super.key});

  @override
  ConsumerState<RoutineCreationScreen> createState() =>
      _RoutineCreationScreenState();
}

class _RoutineCreationScreenState extends ConsumerState<RoutineCreationScreen> {
  final _titleController = TextEditingController();
  TimeOfDay _selectedTime = const TimeOfDay(hour: 8, minute: 0);
  List<bool> _weekDays = List.filled(7, true); // Starts with all days selected
  bool _isConsultingOracle = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("Nova Rotina"),
        backgroundColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // TITLE
            TextField(
              controller: _titleController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: "O que você vai fazer?",
                labelStyle: const TextStyle(color: Colors.grey),
                enabledBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.grey),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.purpleAccent),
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
                  tooltip: "Sugerir Horário",
                ),
              ),
            ),
            const SizedBox(height: 24),

            // TIME PICKER
            const Text(
              "Horário",
              style: TextStyle(color: Colors.grey, fontSize: 16),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _pickTime,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF2C2C2C),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.purpleAccent.withOpacity(0.5),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.access_time, color: Colors.purpleAccent),
                    const SizedBox(width: 8),
                    Text(
                      _selectedTime.format(context),
                      style: const TextStyle(color: Colors.white, fontSize: 18),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // DAY SELECTOR
            const Text(
              "Dias da Semana",
              style: TextStyle(color: Colors.grey, fontSize: 16),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (index) {
                final labels = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];
                final isSelected = _weekDays[index];
                return GestureDetector(
                  onTap: () => setState(() => _weekDays[index] = !isSelected),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected
                          ? Colors.purpleAccent
                          : Colors.grey[800],
                      border: isSelected
                          ? null
                          : Border.all(color: Colors.grey),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      labels[index],
                      style: TextStyle(
                        color: isSelected ? Colors.black : Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 40),

            // SAVE BUTTON
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purpleAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _saveRoutine,
                child: const Text(
                  "Criar Rotina",
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  void _saveRoutine() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Digite um nome para a rotina!")),
      );
      return;
    }

    // Format HH:mm
    final hour = _selectedTime.hour.toString().padLeft(2, '0');
    final minute = _selectedTime.minute.toString().padLeft(2, '0');
    final timeStr = "$hour:$minute";

    ref
        .read(routineControllerProvider.notifier)
        .createRoutine(title: title, timeOfDay: timeStr, weekDays: _weekDays);

    Navigator.pop(context);
  }

  void _consultTheOracle() async {
    final text = _titleController.text;
    if (text.isEmpty) return;

    setState(() => _isConsultingOracle = true);

    try {
      final isar = ref.read(isarProvider);
      final gm = GameMasterService(isar);
      final plan = await gm.generateRoutinePlan(text);

      if (plan.isNotEmpty && mounted) {
        setState(() {
          if (plan['best_time'] != null) {
            final parts = (plan['best_time'] as String).split(':');
            if (parts.length == 2) {
              _selectedTime = TimeOfDay(
                hour: int.parse(parts[0]),
                minute: int.parse(parts[1]),
              );
            }
          }

          if (plan['days_indexes'] != null) {
            _weekDays = List.filled(7, false);
            for (var idx in (plan['days_indexes'] as List)) {
              if (idx is int && idx >= 0 && idx < 7) {
                _weekDays[idx] = true;
              }
            }
          }
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("🕒 O Oráculo ajustou seu relógio biológico!"),
          ),
        );
      }
    } catch (e) {
      // ignore
    } finally {
      if (mounted) setState(() => _isConsultingOracle = false);
    }
  }
}
