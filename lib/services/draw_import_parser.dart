import 'dart:convert';

import '../models/gordo_combination.dart';
import '../models/gordo_draw.dart';

class DrawImportParser {
  const DrawImportParser();

  List<GordoDraw> parse(String source) {
    final contents = source.replaceFirst('\uFEFF', '').trim();
    if (contents.isEmpty) {
      throw const FormatException('El archivo está vacío.');
    }

    if (contents.startsWith('[') || contents.startsWith('{')) {
      return _parseJson(contents);
    }
    return _parseCsv(contents);
  }

  List<GordoDraw> _parseJson(String contents) {
    final Object? decoded;
    try {
      decoded = jsonDecode(contents);
    } on FormatException {
      throw const FormatException(
        'El archivo JSON no tiene un formato válido.',
      );
    }

    final Object? rawDraws;
    if (decoded is List) {
      rawDraws = decoded;
    } else if (decoded is Map<String, dynamic> && decoded['draws'] is List) {
      rawDraws = decoded['draws'];
    } else {
      throw const FormatException(
        'El JSON debe ser una lista de sorteos o contener una lista "draws".',
      );
    }

    final draws = <GordoDraw>[];
    for (var index = 0; index < (rawDraws as List).length; index++) {
      final item = rawDraws[index];
      if (item is! Map<String, dynamic>) {
        throw FormatException('El sorteo ${index + 1} no es un objeto válido.');
      }
      try {
        draws.add(GordoDraw.fromImportJson(item));
      } on FormatException catch (error) {
        throw FormatException('Sorteo ${index + 1}: ${error.message}');
      } on ArgumentError catch (error) {
        throw FormatException('Sorteo ${index + 1}: ${error.message}');
      }
    }
    if (draws.isEmpty) {
      throw const FormatException('El archivo no contiene sorteos.');
    }
    return draws;
  }

  List<GordoDraw> _parseCsv(String contents) {
    final lines = contents.split(RegExp(r'\r?\n'));
    final firstLine = lines.firstWhere(
      (line) => line.trim().isNotEmpty,
      orElse: () => '',
    );
    final delimiter = firstLine.contains(';') ? ';' : ',';
    final draws = <GordoDraw>[];

    for (var index = 0; index < lines.length; index++) {
      final line = lines[index].trim();
      if (line.isEmpty) continue;

      final fields = line
          .split(delimiter)
          .map((field) => field.trim())
          .toList();
      if (draws.isEmpty &&
          (fields.first.toLowerCase().contains('fecha') ||
              fields.first.toLowerCase().contains('date'))) {
        continue;
      }

      try {
        if (fields.length == 2) {
          final date = _parseDate(fields[0]);
          draws.add(
            GordoDraw.fromSelaeJson({
              'fecha_sorteo': _formatIsoDate(date),
              'combinacion': fields[1],
            }),
          );
        } else if (fields.length == 7) {
          final date = _parseDate(fields[0]);
          final numbers = fields
              .sublist(1, 6)
              .map((field) => int.parse(field))
              .toList();
          final clave = int.parse(fields[6]);
          final combination = GordoCombination(numbers: numbers, clave: clave);
          draws.add(
            GordoDraw(
              id: '${_dateKey(date)}:${combination.key}',
              date: date,
              combination: combination,
            ),
          );
        } else {
          throw const FormatException(
            'Usa fecha;n1;n2;n3;n4;n5;clave o fecha;combinacion.',
          );
        }
      } on FormatException catch (error) {
        throw FormatException('Línea ${index + 1}: ${error.message}');
      } on ArgumentError catch (error) {
        throw FormatException('Línea ${index + 1}: ${error.message}');
      }
    }

    if (draws.isEmpty) {
      throw const FormatException('El archivo no contiene sorteos.');
    }
    return draws;
  }

  DateTime _parseDate(String value) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed;

    final match = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(value);
    if (match != null) {
      final day = int.parse(match.group(1)!);
      final month = int.parse(match.group(2)!);
      final year = int.parse(match.group(3)!);
      final date = DateTime(year, month, day);
      if (date.year == year && date.month == month && date.day == day) {
        return date;
      }
    }
    throw FormatException('Fecha no válida: $value');
  }

  String _formatIsoDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  String _dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
