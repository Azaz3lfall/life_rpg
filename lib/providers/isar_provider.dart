import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';

// Provider global para o Isar.
// Inicializa com um erro para forçar o override no main(),
// ou pode ser adaptado para inicializar aqui se preferir.
final isarProvider = Provider<Isar>((ref) {
  throw UnimplementedError('Isar não foi inicializado ainda.');
});
