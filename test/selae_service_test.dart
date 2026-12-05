import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gordo_simple_pro/services/selae_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('requests official ELGR data and orders draws newest first', () async {
    final client = MockClient((request) async {
      expect(request.url.host, 'www.loteriasyapuestas.es');
      expect(request.url.path, '/servicios/buscadorSorteos');
      expect(request.url.queryParameters['game_id'], 'ELGR');
      expect(request.url.queryParameters['celebrados'], 'true');
      expect(request.url.queryParameters['fechaInicioInclusiva'], '20251205');
      expect(request.url.queryParameters['fechaFinInclusiva'], '20261205');
      return http.Response(
        jsonEncode([
          {
            'game_id': 'ELGR',
            'fecha_sorteo': '2026-10-04 21:42:00',
            'id_sorteo': 'older',
            'combinacion': '02 - 03 - 20 - 41 - 47 R(8)',
          },
          {
            'game_id': 'ELGR',
            'fecha_sorteo': '2026-10-11 21:42:00',
            'id_sorteo': 'newer',
            'combinacion': '05 - 27 - 43 - 49 - 52 R(4)',
          },
        ]),
        200,
      );
    });
    final service = SelaeService(client: client);
    addTearDown(service.close);

    final draws = await service.fetchRecentDraws(today: DateTime(2026, 12, 5));

    expect(draws.map((draw) => draw.id), ['newer', 'older']);
  });

  test('reports a non-success response instead of hiding it', () async {
    final service = SelaeService(
      client: MockClient((_) async => http.Response('blocked', 403)),
    );
    addTearDown(service.close);

    await expectLater(
      service.fetchRecentDraws(today: DateTime(2026, 12, 5)),
      throwsA(isA<SelaeException>()),
    );
  });
}
