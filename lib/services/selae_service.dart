import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/gordo_combination.dart';
import '../models/gordo_draw.dart';
import 'draw_import_parser.dart';

class SelaeException implements Exception {
  const SelaeException(this.message);

  final String message;

  @override
  String toString() => message;
}

class DrawHistoryResult {
  const DrawHistoryResult({
    required this.draws,
    required this.sourceName,
  });

  final List<GordoDraw> draws;
  final String sourceName;
}

class SelaeService {
  SelaeService({
    http.Client? client,
    DrawImportParser? parser,
  }) : _client = client ?? http.Client(),
       _parser = parser ?? const DrawImportParser();

  static final Uri lotoideasCsvUri = Uri.parse(
    'https://docs.google.com/spreadsheets/d/e/'
    '2PACX-1vRR678qNlN_3p2dAxRG0LULS6EYmBbEmpfVhCEmsYky6eiuEH3o_mCRc4c2_EevPru_3BJfSV0QwpG8/'
    'pub?output=csv',
  );
  static Uri elGordoYearUri(int year) => Uri.https(
    'www.elgordodelaprimitiva.com.es',
    '/gordoprimitiva/sorteos-$year.html',
  );
  static const _selaeHost = 'www.loteriasyapuestas.es';

  static const _spanishMonths = {
    'ene': 1,
    'feb': 2,
    'mar': 3,
    'abr': 4,
    'may': 5,
    'jun': 6,
    'jul': 7,
    'ago': 8,
    'sep': 9,
    'sept': 9,
    'oct': 10,
    'nov': 11,
    'dic': 12,
  };

  final http.Client _client;
  final DrawImportParser _parser;

  Future<DrawHistoryResult> fetchHistory({DateTime? today}) async {
    final errors = <String>[];

    // Ask the official source first so an old but successful CSV response
    // cannot silently make the on-device history look up to date.
    try {
      final draws = await _fetchFromSelae(today: today);
      _validateFreshness(draws, sourceName: 'SELAE', today: today);
      return DrawHistoryResult(draws: draws, sourceName: 'SELAE');
    } catch (error) {
      errors.add('SELAE: $error');
    }

    try {
      final draws = await _fetchFromLotoideas();
      _validateFreshness(draws, sourceName: 'Lotoideas', today: today);
      return DrawHistoryResult(draws: draws, sourceName: 'Lotoideas');
    } catch (error) {
      errors.add('Lotoideas: $error');
    }

    try {
      final draws = await _fetchFromElGordoComEs(today: today);
      _validateFreshness(
        draws,
        sourceName: 'ElGordoDeLaPrimitiva.com.es',
        today: today,
      );
      return DrawHistoryResult(
        draws: draws,
        sourceName: 'ElGordoDeLaPrimitiva.com.es',
      );
    } catch (error) {
      errors.add('ElGordoDeLaPrimitiva.com.es: $error');
    }

    throw SelaeException(
      'No se pudo actualizar el historial en línea (${errors.join('; ')}).',
    );
  }

  void _validateFreshness(
    List<GordoDraw> draws, {
    required String sourceName,
    DateTime? today,
  }) {
    if (draws.isEmpty) {
      throw SelaeException('$sourceName no devolvió sorteos.');
    }

    final newestDate = draws
        .map((draw) => DateTime(draw.date.year, draw.date.month, draw.date.day))
        .reduce((left, right) => left.isAfter(right) ? left : right);
    final referenceDate = today ?? DateTime.now();
    final todayDate = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );

    if (newestDate.isAfter(todayDate)) {
      throw SelaeException('$sourceName devolvió fechas futuras.');
    }
    if (todayDate.difference(newestDate) > const Duration(days: 14)) {
      throw SelaeException(
        '$sourceName está desactualizado (último sorteo: '
        '${newestDate.day.toString().padLeft(2, '0')}/'
        '${newestDate.month.toString().padLeft(2, '0')}/'
        '${newestDate.year}).',
      );
    }
  }

  Future<List<GordoDraw>> fetchRecentDraws({DateTime? today}) async {
    final result = await fetchHistory(today: today);
    return result.draws;
  }

  Future<List<GordoDraw>> _fetchFromLotoideas() async {
    final response = await _client
        .get(
          lotoideasCsvUri,
          headers: const {
            'Accept': 'text/csv, text/plain;q=0.9, */*;q=0.8',
            'Accept-Language': 'es-ES,es;q=0.9',
          },
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw SelaeException(
        'HTTP ${response.statusCode}',
      );
    }

    final csvText = utf8.decode(response.bodyBytes, allowMalformed: true);
    try {
      final draws = _parser.parse(csvText)
        ..sort((left, right) => right.date.compareTo(left.date));
      return draws;
    } on FormatException catch (error) {
      throw SelaeException('CSV inesperado: ${error.message}');
    }
  }

  Future<List<GordoDraw>> _fetchFromElGordoComEs({DateTime? today}) async {
    final end = today ?? DateTime.now();
    final draws = <GordoDraw>[];

    for (final year in [end.year, end.year - 1]) {
      final response = await _client
          .get(
            elGordoYearUri(year),
            headers: const {
              'Accept': 'text/html,application/xhtml+xml;q=0.9,*/*;q=0.8',
              'Accept-Language': 'es-ES,es;q=0.9',
            },
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) {
        throw SelaeException('HTTP ${response.statusCode} ($year)');
      }

      final html = utf8.decode(response.bodyBytes, allowMalformed: true);
      draws.addAll(_parseElGordoHtmlYear(html, year));
    }

    if (draws.isEmpty) {
      throw const SelaeException('No se encontraron sorteos válidos.');
    }
    draws.sort((left, right) => right.date.compareTo(left.date));
    return draws;
  }

  List<GordoDraw> _parseElGordoHtmlYear(String html, int year) {
    final rowPattern = RegExp(
      r'<tr>\s*'
      r'<td>\s*\d+\s*</td>\s*'
      r'<td>\s*\d+\s*</td>\s*'
      r'<td>\s*(\d{1,2})-([a-zA-Z]{3,4})\s*</td>\s*'
      r'<td>\s*(\d{1,2})\s*</td>\s*'
      r'<td>\s*(\d{1,2})\s*</td>\s*'
      r'<td>\s*(\d{1,2})\s*</td>\s*'
      r'<td>\s*(\d{1,2})\s*</td>\s*'
      r'<td>\s*(\d{1,2})\s*</td>\s*'
      r'<td>\s*(\d)\s*</td>\s*'
      r'</tr>',
      caseSensitive: false,
      dotAll: true,
    );

    final draws = <GordoDraw>[];
    for (final match in rowPattern.allMatches(html)) {
      final day = int.parse(match.group(1)!);
      final monthKey = match.group(2)!.toLowerCase();
      final month = _spanishMonths[monthKey];
      if (month == null) continue;

      final date = DateTime(year, month, day);
      if (date.year != year || date.month != month || date.day != day) {
        continue;
      }

      final numbers = [
        for (var i = 3; i <= 7; i++) int.parse(match.group(i)!),
      ];
      final clave = int.parse(match.group(8)!);
      final combination = GordoCombination(numbers: numbers, clave: clave);
      final dateKey =
          '${year.toString().padLeft(4, '0')}-'
          '${month.toString().padLeft(2, '0')}-'
          '${day.toString().padLeft(2, '0')}';

      draws.add(
        GordoDraw(
          id: '$dateKey:${combination.key}',
          date: date,
          combination: combination,
        ),
      );
    }
    return draws;
  }

  Future<List<GordoDraw>> _fetchFromSelae({DateTime? today}) async {
    final end = today ?? DateTime.now();
    final start = DateTime(end.year - 1, end.month, end.day);
    final uri = Uri.https(_selaeHost, '/servicios/buscadorSorteos', {
      'game_id': 'ELGR',
      'celebrados': 'true',
      'fechaInicioInclusiva': _formatDate(start),
      'fechaFinInclusiva': _formatDate(end),
    });

    final response = await _client
        .get(
          uri,
          headers: const {
            'Accept': 'application/json, text/plain, */*',
            'Accept-Language': 'es-ES,es;q=0.9',
            'User-Agent':
                'Mozilla/5.0 (Android 14; Mobile) AppleWebKit/537.36 Chrome/131.0.0.0 Mobile Safari/537.36',
            'Referer':
                'https://www.loteriasyapuestas.es/es/el-gordo-de-la-primitiva',
          },
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw SelaeException('HTTP ${response.statusCode}');
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const SelaeException(
        'SELAE devolvió una respuesta que no se pudo leer como JSON.',
      );
    }
    if (decoded is! List) {
      throw const SelaeException(
        'SELAE devolvió un formato de historial inesperado.',
      );
    }

    final draws = decoded.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const SelaeException(
          'Un resultado de SELAE no tiene formato válido.',
        );
      }
      return GordoDraw.fromSelaeJson(item);
    }).toList()..sort((left, right) => right.date.compareTo(left.date));
    return draws;
  }

  void close() => _client.close();

  static String _formatDate(DateTime date) =>
      '${date.year}${date.month.toString().padLeft(2, '0')}'
      '${date.day.toString().padLeft(2, '0')}';
}
