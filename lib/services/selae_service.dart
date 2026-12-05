import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/gordo_draw.dart';

class SelaeException implements Exception {
  const SelaeException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SelaeService {
  SelaeService({http.Client? client}) : _client = client ?? http.Client();

  static const _host = 'www.loteriasyapuestas.es';
  final http.Client _client;

  Future<List<GordoDraw>> fetchRecentDraws({DateTime? today}) async {
    final end = today ?? DateTime.now();
    final start = DateTime(end.year - 1, end.month, end.day);
    final uri = Uri.https(_host, '/servicios/buscadorSorteos', {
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
            'User-Agent': 'Mozilla/5.0 (Android 14; Mobile) AppleWebKit/537.36 Chrome/131.0.0.0 Mobile Safari/537.36',
            'Referer':
                'https://www.loteriasyapuestas.es/es/el-gordo-de-la-primitiva',
          },
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw SelaeException(
        'SELAE no permitió consultar el historial (HTTP ${response.statusCode}). '
        'Inténtalo de nuevo más tarde.',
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
