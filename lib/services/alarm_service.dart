import 'package:alarm/alarm.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart'; // For TimeOfDay

class AlarmService {
  static final AlarmService _instance = AlarmService._internal();
  factory AlarmService() => _instance;
  AlarmService._internal();

  Future<void> init() async {
    await Alarm.init();
  }

  // SCHEDULE
  Future<void> scheduleAlarm(
    DateTime time, {
    required int id,
    String? label,
    String? body,
    String? audioPath,
  }) async {
    final soundPath = audioPath ?? await getAlarmSound(id: id);

    final alarmSettings = AlarmSettings(
      id: id,
      dateTime: time,
      assetAudioPath: soundPath,
      loopAudio: true,
      vibrate: true,
      volumeSettings: VolumeSettings.fixed(volume: 1.0),
      notificationSettings: NotificationSettings(
        title: label ?? 'Alarme',
        body: body ?? 'Hora de agir!',
        stopButton: 'Parar',
        icon: 'notification_icon',
      ),
    );

    await Alarm.set(alarmSettings: alarmSettings);
  }

  Future<bool> isRinging(int id) async {
    return await Alarm.isRinging(id);
  }

  Future<AlarmSettings?> getScheduledAlarm({int id = 1}) async {
    return Alarm.getAlarm(id);
  }

  Future<void> stopAlarm(int id) async {
    await Alarm.stop(id);
  }

  // --- RECURRENCE ---
  static const String _recurrenceDaysPref = 'sandman_recurrence_days';
  static const String _recurrenceTimePref =
      'sandman_recurrence_time'; // "HH:mm"

  Future<void> setRecurrenceDays(
    List<bool> days, {
    required int alarmId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final strList = days.map((e) => e ? "1" : "0").toList();
    await prefs.setStringList('${_recurrenceDaysPref}_$alarmId', strList);
  }

  Future<List<bool>> getRecurrenceDays({required int alarmId}) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('${_recurrenceDaysPref}_$alarmId');
    if (list == null || list.length != 7) return List.filled(7, true);
    return list.map((e) => e == "1").toList();
  }

  Future<void> setRecurrenceTime(TimeOfDay time, {required int alarmId}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '${_recurrenceTimePref}_$alarmId',
      "${time.hour}:${time.minute}",
    );
  }

  Future<TimeOfDay?> getRecurrenceTime({required int alarmId}) async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString('${_recurrenceTimePref}_$alarmId');
    if (str == null) return null;
    final parts = str.split(":");
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  // Called when alarm is DISMISSED (Sleep accepted)
  Future<void> dismissAlarm(int id) async {
    await stopAlarm(id);

    // Check recurrence for THIS specific alarm ID
    final days = await getRecurrenceDays(alarmId: id);
    final time = await getRecurrenceTime(alarmId: id);

    // If we have recurrence days set (at least one true) AND a time
    if (time != null && days.contains(true)) {
      await _scheduleNextRecurrence(id, days, time);
    }
  }

  Future<void> _scheduleNextRecurrence(
    int id,
    List<bool> days,
    TimeOfDay time,
  ) async {
    // Calculate next occurrence
    final now = DateTime.now();

    DateTime candidate = now;
    // Iterate up to 8 days to find next match
    for (int i = 1; i <= 8; i++) {
      candidate = now.add(Duration(days: i));
      final weekdayIndex = candidate.weekday - 1; // 0=Mon
      if (weekdayIndex < 7 && days[weekdayIndex]) {
        // Found day
        final nextDt = DateTime(
          candidate.year,
          candidate.month,
          candidate.day,
          time.hour,
          time.minute,
        );

        // Define labels based on ID
        String label = "Alarme";
        if (id == 1) label = "Icelos (Despertar)";
        if (id == 2) label = "Morpheus (Dormir)";

        await scheduleAlarm(nextDt, id: id, label: label);
        print("⏰ Next alarm ($id) scheduled for $nextDt");
        return;
      }
    }
  }

  // --- QR KEY ---
  static const String _qrKeyPref = 'sandman_qr_key';
  Future<void> setQRCodeKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_qrKeyPref, key);
  }

  Future<String?> getQRCodeKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_qrKeyPref);
  }

  Future<void> removeQRCodeKey() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_qrKeyPref);
  }

  // --- SNOOZE ---
  static const String _snoozePref = 'sandman_snooze_enabled';
  Future<void> setSnoozeEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_snoozePref, enabled);
  }

  Future<bool> isSnoozeEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_snoozePref) ?? false;
  }

  Future<void> snoozeAlarm(int id, Duration duration) async {
    await stopAlarm(id);
    final now = DateTime.now();
    final newTime = now.add(duration);
    await scheduleAlarm(
      newTime,
      id: id,
      label: "Soneca",
      body: "Acorde! A soneca acabou.",
    );
  }

  // --- AUDIO ---
  static const String _soundPref = 'sandman_sound_path';
  static final Map<String, String> soundNames = {
    'assets/audio/drums-only-448491.mp3': 'Drums',
    'assets/audio/epic-powerful-logo-196229.mp3': 'Epic',
    'assets/audio/epic-war-combat-scream-352707.mp3': 'War',
  };
  static List<String> get availableSounds => soundNames.keys.toList();

  Future<void> setAlarmSound(String path, {int? id}) async {
    final prefs = await SharedPreferences.getInstance();
    if (id != null) {
      await prefs.setString('${_soundPref}_$id', path);
    } else {
      await prefs.setString(_soundPref, path);
    }
  }

  Future<String> getAlarmSound({int? id}) async {
    final prefs = await SharedPreferences.getInstance();
    String? saved;
    if (id != null) saved = prefs.getString('${_soundPref}_$id');
    saved ??= prefs.getString(_soundPref);
    if (saved != null && soundNames.containsKey(saved)) return saved;
    return 'assets/audio/drums-only-448491.mp3';
  }
}
