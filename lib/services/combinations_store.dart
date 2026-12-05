import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/gordo_combination.dart';

class CombinationsStore {
  static const _storageKey = 'gordo_simple_saved_combinations';

  Future<List<GordoCombination>> load() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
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
    final preferences = await SharedPreferences.getInstance();
    final didSave = await preferences.setString(
      _storageKey,
      jsonEncode(updated.map((item) => item.toJson()).toList()),
    );
    if (!didSave) {
      throw StateError('No se pudo guardar la combinación en este dispositivo.');
    }
    return updated;
  }

  Future<List<GordoCombination>> delete(
    GordoCombination combination,
  ) async {
    final saved = await load();
    final updated = saved.where((item) => item != combination).toList();
    final preferences = await SharedPreferences.getInstance();
    final didSave = await preferences.setString(
      _storageKey,
      jsonEncode(updated.map((item) => item.toJson()).toList()),
    );
    if (!didSave) {
      throw StateError('No se pudo actualizar la lista de combinaciones.');
    }
    return updated;
  }
}
