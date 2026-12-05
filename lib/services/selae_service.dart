import 'dart:convert';

import 'package:http/http.dart' as http;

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
  static const _selaeHost = 'www.loteriasyapuestas.es';

  final http.Client _client;
  final DrawImportParser _parser;

  Future<DrawHistoryResult> fetchHistory({DateTime? today}) async {
    Object? primaryError;
    try {
      final draws = await _fetchFromLotoideas();
      return DrawHistoryResult(draws: draws, sourceName: 'Lotoideas');
    } catch (error) {
      primaryError = error;
    }

    try {
      final draws = await _fetchFromSelae(today: today);
      return DrawHistoryResult(draws: draws, sourceName: 'SELAE');
    } catch (fallbackError) {
      throw SelaeException(
        'No se pudo actualizar el historial en línea '
        '($primaryError; respaldo: $fallbackError).',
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
        'Lotoideas devolvió HTTP ${response.statusCode}.',
      );
    }

    final csvText = utf8.decode(response.bodyBytes, allowMalformed: true);
    try {
      final draws = _parser.parse(csvText)
        ..sort((left, right) => right.date.compareTo(left.date));
      return draws;
    } on FormatException catch (error) {
      throw SelaeException(
        'Lotoideas devolvió un CSV con formato inesperado: ${error.message}',
      );
    }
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
      throw SelaeException(
        'SELAE no permitió consultar el historial (HTTP ${response.statusCode}).',
      );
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
