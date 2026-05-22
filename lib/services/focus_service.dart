import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';

class FocusService {
  final AudioPlayer _player = AudioPlayer();
  Timer? _pomodoroTimer;

  // Music State
  bool _isMusicPlaying = false;
  String? _currentTrack;

  // Pomodoro State
  bool _isPomodoroRunning = false;
  int _remainingSeconds = 1500; // 25 min default
  int _focusDuration = 1500;
  int _restDuration = 300; // 5 min
  PomodoroPhase _phase = PomodoroPhase.Idle;

  // Streams
  final _musicStatusController = StreamController<MusicStatus>.broadcast();
  Stream<MusicStatus> get musicStatusStream => _musicStatusController.stream;

  final _pomodoroStatusController =
      StreamController<PomodoroStatus>.broadcast();
  Stream<PomodoroStatus> get pomodoroStatusStream =>
      _pomodoroStatusController.stream;

  // Hardcoded Assets
  final List<String> _focusTracks = [
    'focus/binaural-birds-woodpecker-19377.mp3',
    'focus/binaural-rythm-siurrealistic-53626.mp3',
    'focus/buddha-em_gong_02-376781.mp3',
    'focus/piano-classical-music-347514.mp3',
    'focus/rainy-day-in-town-with-birds-singing-194011.mp3',
    'focus/singing-bowl-248823.mp3',
    'focus/tibet-96242.mp3',
  ];

  FocusService() {
    _player.onPlayerComplete.listen((_) {
      if (_isMusicPlaying) _playRandomTrack();
    });
  }

  // --- MUSIC LOGIC ---
  void toggleMusic() {
    if (_isMusicPlaying) {
      stopMusic();
    } else {
      startMusic();
    }
  }

  Future<void> startMusic() async {
    _isMusicPlaying = true;
    await _playRandomTrack();
  }

  void stopMusic() {
    _isMusicPlaying = false;
    _player.stop();
    _currentTrack = null;
    _notifyMusic();
  }

  Future<void> _playRandomTrack() async {
    if (!_isMusicPlaying) return;
    final random = Random();
    final track = _focusTracks[random.nextInt(_focusTracks.length)];
    _currentTrack = track;
    await _player.play(AssetSource('audio/$track'));
    _notifyMusic();
  }

  void _notifyMusic() {
    _musicStatusController.add(
      MusicStatus(isPlaying: _isMusicPlaying, trackName: _currentTrack),
    );
  }

  // --- POMODORO LOGIC ---
  void startPomodoro({int focusMin = 25, int restMin = 5}) {
    if (_isPomodoroRunning) return;

    _focusDuration = focusMin * 60;
    _restDuration = restMin * 60;

    // Start with Focus
    _startPhase(PomodoroPhase.Focus);
  }

  void pausePomodoro() {
    _isPomodoroRunning = false;
    _pomodoroTimer?.cancel();
    _notifyPomodoro();
  }

  void resumePomodoro() {
    if (_phase == PomodoroPhase.Idle) return; // Can't resume idle
    _isPomodoroRunning = true;
    _startTimer();
    _notifyPomodoro();
  }

  void stopPomodoro() {
    _isPomodoroRunning = false;
    _pomodoroTimer?.cancel();
    _phase = PomodoroPhase.Idle;
    _remainingSeconds = _focusDuration; // Reset to focus default
    _notifyPomodoro();
  }

  void _startPhase(PomodoroPhase phase) {
    _phase = phase;
    _remainingSeconds = (phase == PomodoroPhase.Focus)
        ? _focusDuration
        : _restDuration;
    _isPomodoroRunning = true;
    _startTimer();
    _notifyPomodoro();
  }

  void _startTimer() {
    _pomodoroTimer?.cancel();
    _pomodoroTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        _remainingSeconds--;
        _notifyPomodoro();
      } else {
        // Phase Complete
        timer.cancel();
        _switchPhase();
      }
    });
  }

  void _switchPhase() {
    // Auto-switch or wait? Let's auto-switch for now or Stop.
    // Ideally we notify user. For now, let's just loop or stop.
    // Let's Loop: Focus -> Rest -> Focus...
    if (_phase == PomodoroPhase.Focus) {
      _startPhase(PomodoroPhase.Rest);
    } else {
      _startPhase(PomodoroPhase.Focus);
    }
  }

  void _notifyPomodoro() {
    _pomodoroStatusController.add(
      PomodoroStatus(
        isRunning: _isPomodoroRunning,
        remainingSeconds: _remainingSeconds,
        phase: _phase,
      ),
    );
  }
}

enum PomodoroPhase { Idle, Focus, Rest }

class MusicStatus {
  final bool isPlaying;
  final String? trackName;
  MusicStatus({required this.isPlaying, this.trackName});
}

class PomodoroStatus {
  final bool isRunning;
  final int remainingSeconds;
  final PomodoroPhase phase;
  PomodoroStatus({
    required this.isRunning,
    required this.remainingSeconds,
    required this.phase,
  });
}
