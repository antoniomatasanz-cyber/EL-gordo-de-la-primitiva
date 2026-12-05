import 'gordo_combination.dart';

class GordoDraw {
  const GordoDraw({
    required this.id,
    required this.date,
    required this.combination,
  });

  final String id;
  final DateTime date;
  final GordoCombination combination;

  factory GordoDraw.fromImportJson(Map<String, dynamic> json) {
    if (json.containsKey('fecha_sorteo') && json.containsKey('combinacion')) {
      return GordoDraw.fromSelaeJson(json);
    }

    final rawDate = json['date'];
    final rawNumbers = json['numbers'] ?? json['numeros'];
    final rawClave = json['clave'];
    if (rawDate is! String ||
        rawNumbers is! List ||
        rawNumbers.any((value) => value is! int) ||
        rawClave is! int) {
      throw const FormatException('Faltan fecha, números o clave del sorteo.');
    }

    final date = DateTime.tryParse(rawDate);
    if (date == null) {
      throw FormatException('Fecha de sorteo no válida: $rawDate');
    }
    final combination = GordoCombination(
      numbers: rawNumbers.cast<int>(),
      clave: rawClave,
    );
    final rawId = json['id'];
    return GordoDraw(
      id: rawId is String
          ? rawId
          : '${date.toIso8601String()}:${combination.key}',
      date: date,
      combination: combination,
    );
  }

  factory GordoDraw.fromSelaeJson(Map<String, dynamic> json) {
    if (json['game_id'] != null && json['game_id'] != 'ELGR') {
      throw const FormatException('El resultado recibido no es de El Gordo.');
    }
    final rawDate = json['fecha_sorteo'];
    final rawCombination = json['combinacion'];
    if (rawDate is! String || rawCombination is! String) {
      throw const FormatException(
        'Faltan la fecha o la combinación del sorteo.',
      );
    }

    final date = DateTime.tryParse(rawDate);
    if (date == null) {
      throw FormatException('Fecha de sorteo no válida: $rawDate');
    }

    final claveMatch = RegExp(
      r'R\s*\(\s*(\d{1,2})\s*\)',
      caseSensitive: false,
    ).firstMatch(rawCombination);
    if (claveMatch == null) {
      throw const FormatException('El resultado no contiene la clave.');
    }
    final numbersText = rawCombination.replaceFirst(claveMatch.group(0)!, '');
    final numbers = RegExp(r'\d+')
        .allMatches(numbersText)
        .map((match) => int.parse(match.group(0)!))
        .toList();
    final combination = GordoCombination(
      numbers: numbers,
      clave: int.parse(claveMatch.group(1)!),
    );
    final rawId = json['id_sorteo'];

    return GordoDraw(
      id: rawId is String
          ? rawId
          : '${date.toIso8601String()}:${combination.key}',
      date: date,
      combination: combination,
    );
  }

  String get formattedDate =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  Map<String, Object> toJson() => {
    'id': id,
    'date': date.toIso8601String(),
    'numbers': combination.numbers,
    'clave': combination.clave,
  };
}
