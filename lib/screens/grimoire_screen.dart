import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:record/record.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../models/models.dart';
import '../providers/grimoire_provider.dart';

class GrimoireScreen extends ConsumerStatefulWidget {
  const GrimoireScreen({super.key});

  @override
  ConsumerState<GrimoireScreen> createState() => _GrimoireScreenState();
}

class _GrimoireScreenState extends ConsumerState<GrimoireScreen> {
  // Audio Playback
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _playingPath;
  bool _isPlaying = false;

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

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
        setState(() {
          _isPlaying = false;
          _playingPath = null;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final grimoireAsync = ref.watch(grimoireProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('O Grimório'), centerTitle: true),
      body: grimoireAsync.when(
        data: (entries) {
          if (entries.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.auto_stories, size: 60, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'O Grimório está vazio.',
                    style: TextStyle(color: Colors.grey),
                  ),
                  Text(
                    'Registre seus pensamentos.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              return Card(
                color: Colors.white10,
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Date Header
                      Text(
                        DateFormat(
                          'dd de MMMM, yyyy - HH:mm',
                          'pt_BR',
                        ).format(entry.date),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white54,
                        ),
                      ),
                      const Divider(color: Colors.white24),

                      // Title & Content
                      if (entry.title.isNotEmpty)
                        Text(
                          entry.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      if (entry.content != null &&
                          entry.content!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          entry.content!,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],

                      // Audio Player
                      if (entry.audioPath != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.black26,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.deepPurpleAccent,
                              child: IconButton(
                                icon: Icon(
                                  (_playingPath == entry.audioPath &&
                                          _isPlaying)
                                      ? Icons.pause
                                      : Icons.play_arrow,
                                  color: Colors.white,
                                ),
                                onPressed: () => _play(entry.audioPath!),
                              ),
                            ),
                            title: const Text(
                              'Nota de Voz',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.mic,
                              color: Colors.white54,
                              size: 16,
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerRight,
                        child: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: Colors.redAccent,
                          ),
                          onPressed: () {
                            ref
                                .read(grimoireProvider.notifier)
                                .deleteEntry(entry);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Erro: $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (_) => const AddEntrySheet(),
          );
        },
        child: const Icon(Icons.edit),
      ),
    );
  }
}

class AddEntrySheet extends ConsumerStatefulWidget {
  const AddEntrySheet({super.key});

  @override
  ConsumerState<AddEntrySheet> createState() => _AddEntrySheetState();
}

class _AddEntrySheetState extends ConsumerState<AddEntrySheet> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();

  // Audio Recording (v5 API)
  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;
  String? _recordedPath;
  Stopwatch _stopwatch = Stopwatch();

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      // Stop
      final path = await _recorder.stop();
      _stopwatch.stop();
      _stopwatch.reset();
      setState(() {
        _isRecording = false;
        _recordedPath = path;
      });
    } else {
      // Start
      if (await _recorder.hasPermission()) {
        final dir = await getApplicationDocumentsDirectory();
        final path = p.join(
          dir.path,
          'grimoire_${DateTime.now().millisecondsSinceEpoch}.m4a',
        );

        // v5 API: RecordConfig
        const config = RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        );

        // Start recording to file
        await _recorder.start(config, path: path);

        _stopwatch.start();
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Novo Registro',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Título (Opcional)'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _contentController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'O que você aprendeu hoje?',
            ),
          ),
          const SizedBox(height: 16),

          // Recorder UI
          GestureDetector(
            onLongPress: () async {
              // Optional: Long press to record
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _isRecording
                    ? Colors.red.withOpacity(0.2)
                    : Colors.white10,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isRecording ? Colors.red : Colors.white24,
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(_isRecording ? Icons.stop : Icons.mic),
                    color: _isRecording ? Colors.red : Colors.white,
                    onPressed: _toggleRecording,
                  ),
                  const SizedBox(width: 8),
                  if (_isRecording)
                    const Text(
                      'Gravando... (Toque para parar)',
                      style: TextStyle(color: Colors.redAccent),
                    )
                  else if (_recordedPath != null)
                    const Text(
                      'Áudio gravado!',
                      style: TextStyle(color: Colors.greenAccent),
                    )
                  else
                    const Text('Gravar nota de voz'),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              if (_titleController.text.isNotEmpty ||
                  _contentController.text.isNotEmpty ||
                  _recordedPath != null) {
                ref
                    .read(grimoireProvider.notifier)
                    .addEntry(
                      title: _titleController.text.isEmpty
                          ? 'Nota Rápida'
                          : _titleController.text,
                      content: _contentController.text,
                      audioPath: _recordedPath,
                    );
                Navigator.pop(context);
              }
            },
            child: const Text('Salvar no Grimório'),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
