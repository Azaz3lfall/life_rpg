import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'isar_provider.dart';
import '../models/models.dart';

class GrimoireNotifier extends StateNotifier<AsyncValue<List<GrimoireEntry>>> {
  final Isar isar;

  GrimoireNotifier(this.isar) : super(const AsyncLoading()) {
    _init();
  }

  void _init() {
    isar.grimoireEntrys
        .where()
        .sortByDateDesc()
        .watch(fireImmediately: true)
        .listen((entries) {
          state = AsyncData(entries);
        });
  }

  Future<void> addEntry({
    required String title,
    String? content,
    String? audioPath,
  }) async {
    final newEntry = GrimoireEntry()
      ..title = title
      ..content = content
      ..audioPath = audioPath
      ..date = DateTime.now();

    await isar.writeTxn(() async {
      await isar.grimoireEntrys.put(newEntry);
    });
  }

  // Alias solicitado pelo usuário para "adicionar notas"
  Future<void> addNote(String title, String content) =>
      addEntry(title: title, content: content);

  Future<void> deleteEntry(GrimoireEntry entry) async {
    await isar.writeTxn(() async {
      await isar.grimoireEntrys.delete(entry.id);
    });
  }
}

final grimoireProvider =
    StateNotifierProvider<GrimoireNotifier, AsyncValue<List<GrimoireEntry>>>((
      ref,
    ) {
      final isar = ref.watch(isarProvider);
      return GrimoireNotifier(isar);
    });
