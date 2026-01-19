import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/alarm_service.dart';
import '../services/sleep_aid_service.dart';
import 'qr_scanner_screen.dart';

class AlarmsMenuScreen extends StatefulWidget {
  const AlarmsMenuScreen({super.key});

  @override
  State<AlarmsMenuScreen> createState() => _AlarmsMenuScreenState();
}

class _AlarmsMenuScreenState extends State<AlarmsMenuScreen> {
  final AlarmService _alarmService = AlarmService();
  DateTime? _icelosTime; // Alarm ID 1
  DateTime? _morpheusTime; // Alarm ID 2
  String? _qrKey;
  bool _snoozeEnabled = false;

  // Individual sounds
  String _icelosSound = 'assets/audio/drums-only-448491.mp3';
  String _morpheusSound = 'assets/audio/drums-only-448491.mp3';

  bool _isLoading = true;
  List<bool> _icelosDays = List.filled(7, true);
  List<bool> _morpheusDays = List.filled(7, true);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final icelos = await _alarmService.getScheduledAlarm(id: 1);
    final morpheus = await _alarmService.getScheduledAlarm(id: 2);
    final key = await _alarmService.getQRCodeKey();

    // Load individual sounds
    final s1 = await _alarmService.getAlarmSound(id: 1);
    final s2 = await _alarmService.getAlarmSound(id: 2);

    // Load recurrence
    final d1 = await _alarmService.getRecurrenceDays(alarmId: 1);
    final d2 = await _alarmService.getRecurrenceDays(alarmId: 2);

    final snooze = await _alarmService.isSnoozeEnabled();

    if (mounted) {
      setState(() {
        _icelosTime = icelos?.dateTime;
        _morpheusTime = morpheus?.dateTime;
        _qrKey = key;
        _icelosSound = s1;
        _morpheusSound = s2;
        _snoozeEnabled = snooze;
        _icelosDays = d1;
        _morpheusDays = d2;
        _isLoading = false;
      });
    }
  }

  Future<void> _setAlarm(int id, String title, String body, Color color) async {
    final TimeOfDay? selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: TimePickerThemeData(
              backgroundColor: Colors.grey[900],
              hourMinuteTextStyle: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              dayPeriodColor: color.withOpacity(0.5),
              dialHandColor: color,
              dialBackgroundColor: Colors.grey[800],
              helpTextStyle: const TextStyle(color: Colors.white70),
            ),
          ),
          child: child!,
        );
      },
    );

    if (selectedTime != null) {
      final now = DateTime.now();
      var dt = DateTime(
        now.year,
        now.month,
        now.day,
        selectedTime.hour,
        selectedTime.minute,
      );
      if (dt.isBefore(now)) {
        dt = dt.add(const Duration(days: 1));
      }

      // Pass the specific sound for this ID
      final soundToUse = (id == 1) ? _icelosSound : _morpheusSound;

      await _alarmService.scheduleAlarm(
        dt,
        id: id,
        label: title,
        body: body,
        audioPath: soundToUse,
      );

      // Save Recurrence
      final days = (id == 1) ? _icelosDays : _morpheusDays;
      await _alarmService.setRecurrenceDays(days, alarmId: id);
      await _alarmService.setRecurrenceTime(selectedTime, alarmId: id);

      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '$title definido para ${selectedTime.format(context)}!',
            ),
            backgroundColor: color.withOpacity(0.8),
          ),
        );
      }
    }
  }

  Future<void> _cancelAlarm(int id) async {
    await _alarmService.stopAlarm(id);
    await _loadData();
  }

  Future<void> _updateSound(int id, String? newPath) async {
    if (newPath == null) return;

    setState(() {
      if (id == 1) _icelosSound = newPath;
      if (id == 2) _morpheusSound = newPath;
    });

    // Save preference
    await _alarmService.setAlarmSound(newPath, id: id);
  }

  Future<void> _registerQRKey() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            const ScannerScreen(alarmId: 0, mode: ScanMode.register),
      ),
    );

    if (result != null && result is String) {
      await _alarmService.setQRCodeKey(result);
      await _loadData();
    }
  }

  Future<void> _removeQRKey() async {
    await _alarmService.removeQRCodeKey();
    await _alarmService.removeQRCodeKey();
    await _loadData();
  }

  Future<void> _toggleSnooze(bool value) async {
    setState(() => _snoozeEnabled = value);
    await _alarmService.setSnoozeEnabled(value);
  }

  Widget _buildAlarmCard(
    String title,
    String subtitle,
    DateTime? time,
    int id,
    Color color,
    IconData icon,
    String currentSound,
  ) {
    final timeStr = time != null
        ? DateFormat('HH:mm').format(time)
        : 'Desativado';

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.2), Colors.black],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left side: Icon + Titles
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 40, color: color),
                    const SizedBox(height: 10),
                    Text(
                      subtitle.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white30,
                        letterSpacing: 2,
                        fontSize: 10,
                      ),
                    ),
                    Text(
                      title,
                      style: TextStyle(
                        color: color,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              if (id == 2) ...[
                StreamBuilder<SleepAidStatus>(
                  stream: sleepAidService.statusStream,
                  builder: (context, snapshot) {
                    final isPlaying = snapshot.data?.isPlaying ?? false;
                    return IconButton(
                      onPressed: () => isPlaying
                          ? sleepAidService.stopSession()
                          : sleepAidService.startSession(),
                      icon: Icon(
                        isPlaying ? Icons.spa : Icons.spa_outlined,
                        color: isPlaying ? Colors.indigoAccent : Colors.grey,
                        size: 32,
                      ),
                      tooltip: "Auxílio de Sono (3h)",
                    );
                  },
                ),
              ],
              // Snooze Rune for Icelos (ID 1)
              if (id == 1) ...[
                GestureDetector(
                  onTap: () => _toggleSnooze(!_snoozeEnabled),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _snoozeEnabled
                          ? Colors.amber.withOpacity(0.2)
                          : Colors.transparent,
                      boxShadow: _snoozeEnabled
                          ? [
                              BoxShadow(
                                color: Colors.amber.withOpacity(0.6),
                                blurRadius: 15,
                                spreadRadius: 2,
                              ),
                            ]
                          : [],
                      border: _snoozeEnabled
                          ? Border.all(color: Colors.amber, width: 2)
                          : Border.all(color: Colors.transparent),
                    ),
                    child: Icon(
                      _snoozeEnabled
                          ? Icons.hourglass_bottom
                          : Icons.hourglass_empty,
                      color: _snoozeEnabled ? Colors.amber : Colors.grey[800],
                      size: 32,
                    ),
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 20),

          // Time Display
          Text(
            timeStr,
            style: TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: time != null ? Colors.white : Colors.grey,
            ),
          ),

          const SizedBox(height: 10),

          // Recurrence
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              "DIAS:",
              style: TextStyle(
                color: Colors.white30,
                letterSpacing: 2,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          _buildDaySelector(id, color),

          const SizedBox(height: 20),

          // Sound Selector
          DropdownButton<String>(
            value: AlarmService.soundNames.containsKey(currentSound)
                ? currentSound
                : AlarmService.soundNames.keys.first,
            dropdownColor: const Color(0xFF2C2C2C),
            style: const TextStyle(color: Colors.white, fontSize: 12),
            underline: Container(height: 1, color: color.withOpacity(0.3)),
            icon: Icon(
              Icons.music_note,
              color: color.withOpacity(0.7),
              size: 16,
            ),
            onChanged: (val) => _updateSound(id, val),
            items: AlarmService.soundNames.entries.map((entry) {
              return DropdownMenuItem<String>(
                value: entry.key,
                child: Text(entry.value),
              );
            }).toList(),
          ),

          const SizedBox(height: 20),

          // Action Buttons
          if (time != null)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent.withOpacity(0.2),
                foregroundColor: Colors.redAccent,
                side: const BorderSide(color: Colors.redAccent),
              ),
              onPressed: () => _cancelAlarm(id),
              icon: const Icon(Icons.stop),
              label: const Text("CANCELAR"),
            )
          else
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: color.withOpacity(0.2),
                foregroundColor: color,
                side: BorderSide(color: color),
              ),
              onPressed: () => _setAlarm(
                id,
                id == 1 ? "Ataque de Ícelo" : "Visita de Morpheus",
                id == 1
                    ? "Acorde ou enfrente o pesadelo!"
                    : "Descanse para recuperar XP.",
                color,
              ),
              icon: const Icon(Icons.add_alarm),
              label: const Text("DEFINIR"),
            ),

          // SECURITY SECTION (Only for Icelos / ID 1)
          if (id == 1) ...[
            const SizedBox(height: 20),
            const Divider(color: Colors.white10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.qr_code_2,
                color: _qrKey != null ? Colors.amber : Colors.grey,
              ),
              title: const Text(
                "Chave Mestra",
                style: TextStyle(color: Colors.white, fontSize: 14),
              ),
              subtitle: Text(
                _qrKey != null ? "Ativado" : "Desativado",
                style: TextStyle(color: Colors.grey[600], fontSize: 10),
              ),
              trailing: Switch(
                value: _qrKey != null,
                onChanged: (val) => val ? _registerQRKey() : _removeQRKey(),
                activeColor: Colors.amber,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nyx (Gerenciador do Sono)'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
      ),
      backgroundColor: const Color(0xFF140C00),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildAlarmCard(
            "Ícelo (Despertar)",
            "Prepare-se para oPesadelo",
            _icelosTime,
            1,
            Colors.redAccent,
            Icons.wb_sunny_outlined,
            _icelosSound,
          ),
          _buildAlarmCard(
            "Morpheus (Dormir)",
            "A recompensa do descanso",
            _morpheusTime,
            2,
            Colors.deepPurpleAccent,
            Icons.nightlight_round,
            _morpheusSound,
          ),
        ],
      ),
    );
  }

  Widget _buildDaySelector(int id, Color activeColor) {
    final labels = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];
    final days = (id == 1) ? _icelosDays : _morpheusDays;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (index) {
        final isSelected = days[index];
        return GestureDetector(
          onTap: () {
            setState(() {
              if (id == 1) _icelosDays[index] = !isSelected;
              if (id == 2) _morpheusDays[index] = !isSelected;
            });
            // Auto-save recurrence when toggling
            final updatedDays = (id == 1) ? _icelosDays : _morpheusDays;
            _alarmService.setRecurrenceDays(updatedDays, alarmId: id);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected ? activeColor : Colors.transparent,
              border: Border.all(
                color: isSelected ? activeColor : Colors.white24,
                width: 1.5,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: activeColor.withOpacity(0.4),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ]
                  : [],
            ),
            child: Text(
              labels[index],
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? Colors.black : Colors.white54,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      }),
    );
  }
}

// Global instance to survive tab switches (simple approach)
final sleepAidService = SleepAidService();
