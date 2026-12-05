import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/gordo_draw.dart';

class DrawsStore {
  static const _storageKey = 'gordo_simple_draw_history';

  Future<List<GordoDraw>> load() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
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

    final preferences = await SharedPreferences.getInstance();
    final didSave = await preferences.setString(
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
