import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/alarm_service.dart';
import '../providers/player_provider.dart';

enum ScanMode { disarm, register }

class ScannerScreen extends ConsumerStatefulWidget {
  final int alarmId;
  final ScanMode mode;

  const ScannerScreen({
    super.key,
    required this.alarmId,
    this.mode = ScanMode.disarm,
  });

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  bool _isScanned = false; // Debounce
  final AlarmService _alarmService = AlarmService();

  @override
  Widget build(BuildContext context) {
    String title = widget.mode == ScanMode.register
        ? 'Registrar Nova Chave'
        : 'Escanear para Desarmar';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (capture) {
              final List<Barcode> barcodes = capture.barcodes;
              if (barcodes.isNotEmpty && !_isScanned) {
                final code = barcodes.first.rawValue;
                if (code != null) {
                  _isScanned = true;
                  _handleScan(code);
                }
              }
            },
          ),
          if (widget.mode == ScanMode.disarm)
            Positioned(
              bottom: 30,
              right: 30,
              child: FloatingActionButton(
                backgroundColor: Colors.red,
                heroTag: 'cheat',
                onPressed: () {
                  _handleDisarmSuccess(isCheat: true);
                },
                child: const Icon(Icons.close),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _handleScan(String code) async {
    if (widget.mode == ScanMode.register) {
      // Return the code to the dialog to be saved
      Navigator.pop(context, code);
      return;
    }

    if (widget.mode == ScanMode.disarm) {
      // 1. Check if a specific key is required
      final requiredKey = await _alarmService.getQRCodeKey();

      if (requiredKey != null) {
        if (code != requiredKey) {
          // Wrong Code!
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'CÓDIGO INCORRETO! O Sandman ri da sua tentativa.',
                ),
                backgroundColor: Colors.red,
                duration: Duration(seconds: 2),
              ),
            );
            // Allow scanning again after a delay
            Future.delayed(
              const Duration(seconds: 2),
              () => _isScanned = false,
            );
          }
          return;
        }
      }

      // Success
      _handleDisarmSuccess();
    }
  }

  Future<void> _handleDisarmSuccess({bool isCheat = false}) async {
    // 1. Stop Alarm
    await _alarmService.stopAlarm(widget.alarmId);

    if (!mounted) return;

    if (isCheat) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Você trapaceou! Sem XP para você.')),
      );
    } else {
      ref.read(playerControllerProvider.notifier).addXP(50);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('O Sandman foi derrotado! +50 XP')),
      );
    }

    // Go back to Dashboard (Pop all until root)
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}
