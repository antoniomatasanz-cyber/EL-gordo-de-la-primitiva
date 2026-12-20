import 'dart:convert';

import '../models/gordo_draw.dart';
import 'secure_prefs.dart';

class DrawsStore {
  DrawsStore({SecurePrefs? securePrefs})
    : _prefs = securePrefs ?? SecurePrefs();

  static const _storageKey = 'gordo_simple_draw_history';
  final SecurePrefs _prefs;

  Future<List<GordoDraw>> load() async {
    final raw = await _prefs.read(_storageKey);
    if (raw == null) return [];

    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('El historial guardado no es válido.');
    }
    return decoded.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Un sorteo guardado no es válido.');
      }
      return GordoDraw.fromImportJson(item);
    }).toList();
  }

  Future<List<GordoDraw>> merge(List<GordoDraw> newDraws) async {
    final drawsByKey = <String, GordoDraw>{
      for (final draw in await load()) _keyFor(draw): draw,
    };
    for (final draw in newDraws) {
      drawsByKey[_keyFor(draw)] = draw;
    }
    final merged = drawsByKey.values.toList()
      ..sort((left, right) => right.date.compareTo(left.date));

    final didSave = await _prefs.write(
      _storageKey,
      jsonEncode(merged.map((draw) => draw.toJson()).toList()),
    );
    if (!didSave) {
      throw StateError('No se pudo guardar el historial en este dispositivo.');
    }
    return merged;
  }

  String _keyFor(GordoDraw draw) =>
      '${draw.date.year}-${draw.date.month.toString().padLeft(2, '0')}-'
      '${draw.date.day.toString().padLeft(2, '0')}';
}
