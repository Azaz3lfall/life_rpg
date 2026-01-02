import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'isar_provider.dart';
import '../models/models.dart';

class GrimoireNotifier extends StateNotifier<AsyncValue<List<GrimoireEntry>>> {
  final Isar isar;

  GrimoireNotifier(this.isar) : super(const AsyncLoading()) {
    loadEntries();
  }

  Future<void> loadEntries() async {
    try {
      final entries = await isar.grimoireEntrys
          .where()
          .sortByDateDesc()
          .findAll();
      state = AsyncData(entries);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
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
    loadEntries();
  }

  Future<void> deleteEntry(GrimoireEntry entry) async {
    await isar.writeTxn(() async {
      await isar.grimoireEntrys.delete(entry.id);
    });
    loadEntries();
  }
}

final grimoireProvider =
    StateNotifierProvider<GrimoireNotifier, AsyncValue<List<GrimoireEntry>>>((
      ref,
    ) {
      final isar = ref.watch(isarProvider);
      return GrimoireNotifier(isar);
    });
