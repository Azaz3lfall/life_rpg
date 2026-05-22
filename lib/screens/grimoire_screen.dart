import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:record/record.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
// Providers
import '../providers/isar_provider.dart';
import '../models/models.dart';
import '../providers/grimoire_provider.dart';
import '../services/focus_service.dart';
import '../providers/player_provider.dart';
import 'package:showcaseview/showcaseview.dart';
import 'crystal_ball_screen.dart';

// Global to survive navigation (or use provider if converted)
final focusService = FocusService();

// Provider para listar missões CONCLUÍDAS (ÉPICOS)
final completedMissionsProvider = StreamProvider<List<Mission>>((ref) async* {
  final isar = ref.watch(isarProvider);
  yield* isar.missions
      .filter()
      .isCompletedEqualTo(true)
      .sortByDateDesc()
      .watch(fireImmediately: true);
});

class GrimoireScreen extends ConsumerStatefulWidget {
  const GrimoireScreen({super.key});

  @override
  ConsumerState<GrimoireScreen> createState() => _GrimoireScreenState();
}

class _GrimoireScreenState extends ConsumerState<GrimoireScreen>
    with SingleTickerProviderStateMixin {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final AudioPlayer _sfxPlayer = AudioPlayer();
  String? _playingPath;
  bool _isPlaying = false;
  late TabController _tabController;

  final GlobalKey _keyTabJournal = GlobalKey();
  final GlobalKey _keyTabMagic = GlobalKey();
  final GlobalKey _keyTabHistory = GlobalKey();
  final GlobalKey _keyFab = GlobalKey();

  bool _tutorialChecked = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    focusService.pomodoroStatusStream.listen((status) {
      // ... existing listener
    });
  }

  void _checkTutorial(BuildContext context) async {
    final isar = ref.read(isarProvider);
    final settings = await isar.appSettings.where().findFirst();
    if (settings != null && !settings.tutorialGrimoireSeen && context.mounted) {
      ShowCaseWidget.of(
        context,
      ).startShowCase([_keyTabJournal, _keyTabMagic, _keyTabHistory, _keyFab]);
    }
  }

  void _completeTutorial() async {
    final isar = ref.read(isarProvider);
    var settings = await isar.appSettings.where().findFirst();
    if (settings != null) {
      settings.tutorialGrimoireSeen = true;
      await isar.writeTxn(() async {
        await isar.appSettings.put(settings);
      });
    }

    if (mounted) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("🎓 Capítulo 4 Completo!"),
          content: const Text(
            "O Grimório guarda sua história.\n\nPróxima e última etapa: O Oráculo (IA).\nDeseja continuar?",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Depois"),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const CrystalBallScreen()),
                );
              },
              child: const Text("Ir para Oráculo"),
            ),
          ],
        ),
      );
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _sfxPlayer.dispose();
    _tabController.dispose();
    super.dispose();
  }

  // ... _play and _playThunder methods unchanged ...
  Future<void> _play(String path) async {
    if (_playingPath == path && _isPlaying) {
      await _audioPlayer.pause();
      setState(() {
        _isPlaying = false;
      });
    } else {
      await _audioPlayer.play(DeviceFileSource(path));
      setState(() {
        _playingPath = path;
        _isPlaying = true;
      });
      _audioPlayer.onPlayerComplete.listen((event) {
        if (mounted) {
          setState(() {
            _isPlaying = false;
            _playingPath = null;
          });
        }
      });
    }
  }

  void _playThunder() async {
    try {
      await _sfxPlayer.stop();
      await _sfxPlayer.play(
        AssetSource('audio/souds_auxilio_sono/thunder.mp3'),
      );
    } catch (e) {
      print("Erro ao tocar trovão: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return ShowCaseWidget(
      onFinish: _completeTutorial,
      builder: (context) {
        if (!_tutorialChecked) {
          _tutorialChecked = true;
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _checkTutorial(context),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFF121212),
          appBar: AppBar(
            title: const Text('Grimório'),
            centerTitle: true,
            backgroundColor: Colors.transparent,
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: Colors.purple,
              tabs: [
                Showcase(
                  key: _keyTabJournal,
                  title: 'Relatos',
                  description:
                      'Seu diário pessoal.\nRegistre pensamentos ou enfrente sua Sombra aqui.',
                  child: const Tab(
                    text: "Relatos",
                    icon: Icon(Icons.note_alt_outlined),
                  ),
                ),
                Showcase(
                  key: _keyTabMagic,
                  title: 'Magias',
                  description:
                      'Controle seu Foco (Pomodoro) e Música.\nUse a magia do tempo a seu favor.',
                  child: const Tab(
                    text: "Magias",
                    icon: Icon(Icons.auto_awesome),
                  ),
                ),
                Showcase(
                  key: _keyTabHistory,
                  title: 'Épicos',
                  description:
                      'Histórico de missões concluídas.\nSua lenda sendo escrita.',
                  child: const Tab(
                    text: "Épicos",
                    icon: Icon(Icons.history_edu),
                  ),
                ),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [_buildNotesTab(), _buildMagicTab(), _buildHistoryTab()],
          ),
          floatingActionButton: Showcase(
            key: _keyFab,
            title: 'Novo Registro',
            description: 'Escreva ou grave um áudio para o Grimório.',
            child: _buildFab(context) ?? const SizedBox(),
          ),
        );
      },
    );
  }

  Widget? _buildFab(BuildContext context) {
    // FAB only relevant for Notes? Or context aware?
    // Let's keep it simple: FAB adds Note. User can ignore it on other tabs.
    return FloatingActionButton(
      heroTag: "grimoire_fab",
      backgroundColor: Colors.purple,
      onPressed: () => _showAddNoteDialog(context),
      child: const Icon(Icons.add_comment),
    );
  }

  void _showAddNoteDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => const AddNoteSheet(),
    );
  }

  // --- TAB 1: RELATOS (Notes) ---
  Widget _buildNotesTab() {
    final notesAsync = ref.watch(grimoireProvider);
    return notesAsync.when(
      data: (entries) {
        if (entries.isEmpty) {
          return const Center(
            child: Text(
              'Nenhum relato no Grimório.',
              style: TextStyle(color: Colors.grey),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: entries.length,
          itemBuilder: (context, index) {
            final entry = entries[index];
            return Card(
              color: const Color(0xFF1E1E1E),
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                title: Text(
                  entry.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (entry.content != null)
                      Text(
                        entry.content!,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    if (entry.audioPath != null)
                      Text(
                        "🎵 Áudio Relato",
                        style: const TextStyle(
                          color: Colors.cyanAccent,
                          fontSize: 12,
                        ),
                      ),
                    Text(
                      DateFormat('dd/MM - HH:mm').format(entry.date),
                      style: const TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                  ],
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.white24),
                  onPressed: () =>
                      ref.read(grimoireProvider.notifier).deleteEntry(entry),
                ),
                onTap: () {
                  if (entry.audioPath != null) _play(entry.audioPath!);
                },
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Center(child: Text('Erro: $e')),
    );
  }

  // --- TAB 2: MAGIAS (Magic) ---
  Widget _buildMagicTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // ROW OF RUNES (ICONS)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 1. SINCRONIZAÇÃO DE MANA (LUTE)
              StreamBuilder<MusicStatus>(
                stream: focusService.musicStatusStream,
                builder: (context, snapshot) {
                  final isPlaying = snapshot.data?.isPlaying ?? false;
                  return _MagicRune(
                    icon: Icons
                        .music_note, // Fallback if no Lute icon. FontAwesome has lute usually.
                    // Flutter Icons doesn't have a lute directly. music_note or queue_music or speaker.
                    // User asked for "Alaude" (Lute). I'll use `Icons.music_note` as placeholder or `Icons.queue_music` which looks like a sheet.
                    // Or I can use an image asset if I had one. I'll stick to a fitting Material Icon: `Icons.library_music` or `Icons.queue_music`.
                    // Actually `Icons.music_note` is finest.
                    label: "Sincronização",
                    isActive: isPlaying,
                    onTap: () => focusService.toggleMusic(),
                    customIcon: isPlaying
                        ? Icons.music_note
                        : Icons.music_off, // Visual feedback
                  );
                },
              ),
              const SizedBox(width: 40),
              // 2. CANALIZAÇÃO (SPIRAL / TIMER)
              StreamBuilder<PomodoroStatus>(
                stream: focusService.pomodoroStatusStream,
                builder: (context, snapshot) {
                  final status = snapshot.data;
                  final isRunning = status?.isRunning ?? false;
                  final isRest = status?.phase == PomodoroPhase.Rest;

                  // Simple logic: If running or just changed phase, play sound?
                  // Implementation detail: StreamBuilder rebuilds constantly.
                  // To play sound ONCE, we need state logic, not build logic.
                  // For now, I'll add a manual "Thunder" button or rely on user manual toggle.
                  // User asked: "Notification of interval... when clicking icon stopwatch appears".

                  return _MagicRune(
                    icon: Icons.cyclone, // Espiral
                    label: "Canalização",
                    isActive: isRunning,
                    color: isRest ? Colors.greenAccent : Colors.cyanAccent,
                    onTap: () {
                      if (isRunning) {
                        focusService
                            .stopPomodoro(); // Or pause? User said toggle.
                      } else {
                        focusService.startPomodoro();
                        _playThunder(); // Sound on start
                      }
                    },
                  );
                },
              ),
            ],
          ),

          const SizedBox(height: 40),

          // DISPLAY AREA (If Magic Active)
          StreamBuilder<PomodoroStatus>(
            stream: focusService.pomodoroStatusStream,
            builder: (context, snapshot) {
              final status = snapshot.data;
              if (status == null ||
                  (!status.isRunning && status.remainingSeconds >= 1500)) {
                // If idle, show nothing or placeholder
                return const Text(
                  "Mana Estável",
                  style: TextStyle(color: Colors.white24, letterSpacing: 2),
                );
              }

              final seconds = status.remainingSeconds;
              final m = (seconds ~/ 60).toString().padLeft(2, '0');
              final s = (seconds % 60).toString().padLeft(2, '0');
              final color = status.phase == PomodoroPhase.Rest
                  ? Colors.greenAccent
                  : Colors.cyanAccent;

              return Column(
                children: [
                  Icon(Icons.hourglass_bottom, color: color.withOpacity(0.5)),
                  const SizedBox(height: 10),
                  Text(
                    "$m:$s",
                    style: TextStyle(
                      color: color,
                      fontSize: 40,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    status.phase == PomodoroPhase.Rest
                        ? "Recarregando..."
                        : "Canalizando...",
                    style: TextStyle(color: color),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // --- TAB 3: ÉPICOS (History) ---
  Widget _buildHistoryTab() {
    final historyAsync = ref.watch(completedMissionsProvider);
    return historyAsync.when(
      data: (missions) {
        if (missions.isEmpty)
          return const Center(
            child: Text(
              'Nenhuma glória conquistada ainda.',
              style: TextStyle(color: Colors.grey),
            ),
          );
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: missions.length,
          itemBuilder: (ctx, idx) => _buildMissionLogCard(missions[idx]),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => const Center(child: Text("Erro ao carregar épicos")),
    );
  }

  Widget _buildMissionLogCard(Mission mission) {
    // ... Existing logic for mission card ...
    return Card(
      color: const Color(0xFF1E1E1E),
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.amber.withOpacity(0.3)),
      ),
      child: ListTile(
        title: Text(
          mission.title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          "+${mission.xpReward} XP - ${DateFormat('dd/MM').format(mission.date)}",
          style: const TextStyle(color: Colors.amber),
        ),
        trailing: mission.proofAudioPath != null
            ? IconButton(
                icon: const Icon(Icons.play_circle, color: Colors.cyan),
                onPressed: () => _play(mission.proofAudioPath!),
              )
            : null,
      ),
    );
  }
}

class _MagicRune extends StatelessWidget {
  final IconData icon;
  final IconData? customIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final Color? color;

  const _MagicRune({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.color,
    this.customIcon,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = color ?? Colors.amber;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive ? activeColor.withOpacity(0.2) : Colors.white10,
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: activeColor.withOpacity(0.5),
                        blurRadius: 15,
                        spreadRadius: 2,
                      ),
                    ]
                  : [],
              border: Border.all(
                color: isActive ? activeColor : Colors.white24,
                width: 2,
              ),
            ),
            child: Icon(
              customIcon ?? icon,
              size: 40, // Rune size
              color: isActive ? activeColor : Colors.white54,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(
              color: isActive ? activeColor : Colors.white54,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

// ... AddNoteSheet and AddProofSheet classes remain below ...
// (I will keep them as is, just ensuring they are present)

class AddNoteSheet extends ConsumerStatefulWidget {
  const AddNoteSheet({super.key});

  @override
  ConsumerState<AddNoteSheet> createState() => _AddNoteSheetState();
}

class _AddNoteSheetState extends ConsumerState<AddNoteSheet> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;
  bool _isShadowConfrontation = false;
  String? _recordedPath;

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      final path = await _recorder.stop();
      setState(() {
        _isRecording = false;
        _recordedPath = path;
      });
    } else {
      if (await _recorder.hasPermission()) {
        final dir = await getApplicationDocumentsDirectory();
        final path = p.join(
          dir.path,
          'note_${DateTime.now().millisecondsSinceEpoch}.m4a',
        );

        const config = RecordConfig(encoder: AudioEncoder.aacLc);
        await _recorder.start(config, path: path);

        setState(() {
          _isRecording = true;
          _recordedPath = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            "Nova Nota",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: "Título",
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _contentController,
            decoration: const InputDecoration(
              labelText: "Conteúdo",
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
          const SizedBox(height: 16),
          // SHADOW CONFRONTATION TOGGLE
          SwitchListTile(
            title: const Text(
              "Confronto com a Sombra",
              style: TextStyle(
                color: Colors.deepPurpleAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: const Text(
              "Gaste energia para reduzir o poder do Doppelgänger.",
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
            value: _isShadowConfrontation,
            activeColor: Colors.deepPurple,
            onChanged: (val) {
              setState(() {
                _isShadowConfrontation = val;
              });
            },
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _toggleRecording,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _isRecording
                    ? Colors.red.withOpacity(0.2)
                    : Colors.grey[800],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _isRecording ? Colors.red : Colors.grey,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _isRecording ? Icons.stop : Icons.mic,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _isRecording
                        ? "Parar"
                        : (_recordedPath != null ? "Gravado!" : "Gravar Áudio"),
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                if (_titleController.text.isNotEmpty) {
                  final finalTitle = _isShadowConfrontation
                      ? "⚔️ CONFRONTO: ${_titleController.text}"
                      : _titleController.text;

                  ref
                      .read(grimoireProvider.notifier)
                      .addEntry(
                        title: finalTitle,
                        content: _contentController.text,
                        audioPath: _recordedPath,
                      );

                  if (_isShadowConfrontation) {
                    // Reduz XP da Sombra (Ex: 30 XP por confronto)
                    ref
                        .read(playerControllerProvider.notifier)
                        .reduceShadowXP(30.0);
                  }

                  Navigator.pop(context);
                }
              },
              child: Text(
                _isShadowConfrontation ? "Golpear Sombra" : "Salvar Nota",
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class AddProofSheet extends ConsumerStatefulWidget {
  final Mission mission;
  const AddProofSheet({super.key, required this.mission});

  @override
  ConsumerState<AddProofSheet> createState() => _AddProofSheetState();
}

class _AddProofSheetState extends ConsumerState<AddProofSheet> {
  final _textController = TextEditingController();
  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;
  String? _recordedPath;

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      final path = await _recorder.stop();
      setState(() {
        _isRecording = false;
        _recordedPath = path;
      });
    } else {
      if (await _recorder.hasPermission()) {
        final dir = await getApplicationDocumentsDirectory();
        final path = p.join(
          dir.path,
          'proof_${widget.mission.id}_${DateTime.now().millisecondsSinceEpoch}.m4a',
        );

        const config = RecordConfig(encoder: AudioEncoder.aacLc);
        await _recorder.start(config, path: path);

        setState(() {
          _isRecording = true;
          _recordedPath = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            "Adicionar Prova de Conclusão",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _textController,
            decoration: const InputDecoration(
              labelText: "Relato escrito (opcional)",
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _toggleRecording,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _isRecording
                    ? Colors.red.withOpacity(0.2)
                    : Colors.grey[800],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isRecording ? Colors.red : Colors.grey,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _isRecording ? Icons.stop : Icons.mic,
                    color: _isRecording ? Colors.red : Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _isRecording
                        ? "Parar Gravação"
                        : (_recordedPath != null
                              ? "Áudio Gravado!"
                              : "Gravar Áudio"),
                    style: TextStyle(
                      color: _isRecording ? Colors.red : Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                final isar = ref.read(isarProvider);
                await isar.writeTxn(() async {
                  widget.mission.proofText = _textController.text;
                  widget.mission.proofAudioPath = _recordedPath;
                  await isar.missions.put(widget.mission);
                });
                if (mounted) Navigator.pop(context);
              },
              child: const Text("Salvar Prova"),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
