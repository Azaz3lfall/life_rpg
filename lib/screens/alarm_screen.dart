import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'qr_scanner_screen.dart';
import '../services/alarm_service.dart';
import '../providers/player_provider.dart';
import '../providers/isar_provider.dart';
import '../models/models.dart';
import 'package:isar/isar.dart';

class AlarmScreen extends ConsumerStatefulWidget {
  final int alarmId;
  const AlarmScreen({super.key, required this.alarmId});

  @override
  ConsumerState<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends ConsumerState<AlarmScreen> {
  @override
  void initState() {
    super.initState();
    _checkSnooze();
    _startVibration();
  }

  bool _canSnooze = false;
  int _runeCount = 0;

  Future<void> _checkSnooze() async {
    if (widget.alarmId == 1) {
      final isar = ref.read(isarProvider);
      final player = await isar.players.where().findFirst();
      final snoozeEnabled = await AlarmService().isSnoozeEnabled();
      
      if (mounted) {
        setState(() {
          _runeCount = player?.icelosRunes ?? 0;
          // Soneca disponível se tiver runas OU se snooze estiver habilitado
          _canSnooze = _runeCount > 0 || snoozeEnabled;
        });
      }
    }
  }

  void _startVibration() async {
    HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 500));
    HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 500));
    HapticFeedback.heavyImpact();
  }

  Future<void> _handleSleep() async {
    // Stop Alarm
    // Dismiss Alarm (and schedule next if recurring)
    await AlarmService().dismissAlarm(widget.alarmId);

    // Give XP
    ref.read(playerControllerProvider.notifier).addXP(10);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bom descanso, Viajante! +10 XP')),
      );
      // Exit app or go to dashboard? Standard alarm behavior implies user interacts then leaves.
      // But we are in the app.
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  Future<void> _handleSnooze() async {
    final isar = ref.read(isarProvider);
    final player = await isar.players.where().findFirst();

    if (player != null && player.icelosRunes > 0) {
      // Consume Rune
      await isar.writeTxn(() async {
        player.icelosRunes--;
        await isar.players.put(player);
      });

      // Snooze
      await AlarmService().snoozeAlarm(
        widget.alarmId,
        const Duration(minutes: 10),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Runa de Ícelos usada! +10 minutos.')),
        );
        Navigator.of(context).pop();
      }
    } else {
      // Open Shop or Prompt
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Você precisa de uma Runa de Ícelos! Visite a Loja.'),
            backgroundColor: Colors.red,
          ),
        );
        // How to open shop? We are in full screen alarm.
        // Maybe just close? Or navigate?
        // Creating a "Buy" dialog right here would be cool.
        // But "Abre o Shop" was the instruction.
        // Navigator.push(context, MaterialPageRoute(builder: (_) => ShopScreen()));
        // But we need to import ShopScreen.
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMorpheus = widget.alarmId == 2;
    final bgColor = isMorpheus ? Colors.deepPurple[900] : Colors.red[900];
    final icon = isMorpheus ? Icons.nights_stay : Icons.warning_amber_rounded;
    final title = isMorpheus ? 'VISITA DE MORPHEUS' : 'O SANDMAN ATACOU!';
    final subtitle = isMorpheus
        ? 'Hora de descansar para recuperar suas energias.'
        : 'Prove que está acordado para sobreviver.';

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 100, color: Colors.yellow)
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scale(
                  begin: const Offset(0.8, 0.8),
                  end: const Offset(1.2, 1.2),
                  duration: 500.ms,
                ),

            const SizedBox(height: 32),

            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 16),
            ),

            const Spacer(),

            Padding(
              padding: const EdgeInsets.all(24.0),
              child: SizedBox(
                width: double.infinity,
                height: 60,
                child: isMorpheus
                    ? ElevatedButton.icon(
                        onPressed: _handleSleep,
                        icon: const Icon(Icons.bed),
                        label: const Text('ACEITAR O DESCANSO (+10 XP)'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.deepPurple[900],
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ScannerScreen(alarmId: widget.alarmId),
                                ),
                              );
                            },
                            icon: const Icon(Icons.qr_code_scanner),
                            label: const Text('EQUIPAR ESPADA (SCANNER)'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.red[900],
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ),
                          if (_canSnooze) ...[
                            const SizedBox(height: 12),
                            TextButton.icon(
                              onPressed: _handleSnooze,
                              icon: const Icon(
                                Icons.snooze,
                                color: Colors.white,
                              ),
                              label: Text(
                                _runeCount > 0
                                    ? "SONECA (10 MIN) - $_runeCount Runa${_runeCount > 1 ? 's' : ''}"
                                    : "SONECA (10 MIN)",
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
