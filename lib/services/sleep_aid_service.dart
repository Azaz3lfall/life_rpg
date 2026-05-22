import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';

class SleepAidService {
  final AudioPlayer _player = AudioPlayer();
  Timer? _sessionTimer;
  Timer?
  _pollTimer; // Optional, if we want to update UI precisely, but UI can handle its own ticker.

  // Hardcoded list from assets
  final List<String> _tracks = [
    'souds_auxilio_sono/fire.mp3',
    'souds_auxilio_sono/rain-and-little-storm.mp3',
    'souds_auxilio_sono/rain-on-umbrella-binaural-sound-240701.mp3',
    'souds_auxilio_sono/rain.mp3',
    'souds_auxilio_sono/thunder.mp3',
  ];

  DateTime? _sessionendTime;
  String? _currentTrack;
  bool _isPlaying = false;

  // Stream controller to notify UI of status changes
  final _statusController = StreamController<SleepAidStatus>.broadcast();
  Stream<SleepAidStatus> get statusStream => _statusController.stream;

  SleepAidService() {
    // Listen to player completion to play next random track
    _player.onPlayerComplete.listen((event) {
      if (_isPlaying) {
        _playRandomTrack();
      }
    });
  }

  void startSession({Duration duration = const Duration(hours: 3)}) {
    if (_isPlaying) stopSession();

    _isPlaying = true;
    _sessionendTime = DateTime.now().add(duration);

    _playRandomTrack();

    // Set timer to stop everything after duration
    _sessionTimer = Timer(duration, () {
      stopSession();
    });

    _notifyStatus();
  }

  void stopSession() {
    _isPlaying = false;
    _player.stop();
    _sessionTimer?.cancel();
    _sessionendTime = null;
    _currentTrack = null;
    _notifyStatus();
  }

  Future<void> _playRandomTrack() async {
    if (!_isPlaying) return;

    final random = Random();
    final nextTrack = _tracks[random.nextInt(_tracks.length)];
    _currentTrack = nextTrack;

    // Use AssetSource. prefix is 'assets/' by default for AudioPlayer?
    // Usually AudioPlayer(AssetSource('path')) expects 'assets/path' to exist.
    // The list above is relative to 'assets/audio/'.
    // Let's check AudioPlayer docs or assumption.
    // AssetSource('audio/filename.mp3') maps to 'assets/audio/filename.mp3'.
    await _player.play(AssetSource('audio/$nextTrack'));
    _notifyStatus();
  }

  void _notifyStatus() {
    _statusController.add(
      SleepAidStatus(
        isPlaying: _isPlaying,
        currentTrack: _currentTrack,
        sessionEndTime: _sessionendTime,
      ),
    );
  }
}

class SleepAidStatus {
  final bool isPlaying;
  final String? currentTrack;
  final DateTime? sessionEndTime;

  SleepAidStatus({
    required this.isPlaying,
    this.currentTrack,
    this.sessionEndTime,
  });
}
