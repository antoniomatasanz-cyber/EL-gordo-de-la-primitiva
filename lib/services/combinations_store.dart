import 'dart:convert';

import '../models/gordo_combination.dart';
import 'secure_prefs.dart';

class CombinationsStore {
  CombinationsStore({SecurePrefs? securePrefs})
    : _prefs = securePrefs ?? SecurePrefs();

  static const _storageKey = 'gordo_simple_saved_combinations';
  final SecurePrefs _prefs;

  Future<List<GordoCombination>> load() async {
    final raw = await _prefs.read(_storageKey);
    if (raw == null) return [];

    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('El archivo de combinaciones no es válido.');
    }
    return decoded.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Una combinación guardada no es válida.');
      }
      return GordoCombination.fromJson(item);
    }).toList();
  }

  Future<List<GordoCombination>> save(GordoCombination combination) async {
    final saved = await load();
    if (saved.contains(combination)) return saved;

    final updated = [combination, ...saved];
    final didSave = await _prefs.write(
      _storageKey,
      jsonEncode(updated.map((item) => item.toJson()).toList()),
    );
    if (!didSave) {
      throw StateError(
        'No se pudo guardar la combinación en este dispositivo.',
      );
    }
    return updated;
  }

  Future<List<GordoCombination>> delete(GordoCombination combination) async {
    final saved = await load();
    final updated = saved.where((item) => item != combination).toList();
    final didSave = await _prefs.write(
      _storageKey,
      jsonEncode(updated.map((item) => item.toJson()).toList()),
    );
    if (!didSave) {
      throw StateError('No se pudo actualizar la lista de combinaciones.');
    }
    return updated;
  }
}
