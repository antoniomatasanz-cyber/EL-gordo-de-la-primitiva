import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gordo_simple_pro/services/draw_import_parser.dart';
import 'package:gordo_simple_pro/services/selae_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('fetches Lotoideas CSV as primary source and orders newest first', () async {
    final client = MockClient((request) async {
      expect(request.url, SelaeService.lotoideasCsvUri);
      return http.Response(
        'FECHA,COMB. GANADORA,,,,,CLAVE / R\n'
        '04/10/2026,02,03,20,41,47,8\n'
        '11/10/2026,05,27,43,49,52,4\n',
        200,
        headers: {'content-type': 'text/csv; charset=utf-8'},
      );
    });
    final service = SelaeService(client: client);
    addTearDown(service.close);

    final result = await service.fetchHistory(today: DateTime(2026, 12, 5));

    expect(result.sourceName, 'Lotoideas');
    expect(result.draws.map((draw) => draw.formattedDate), [
      '11/10/2026',
      '04/10/2026',
    ]);
    expect(result.draws.first.combination.clave, 4);
  });

  test('falls back to SELAE when primary Lotoideas source fails', () async {
    final client = MockClient((request) async {
      if (request.url.host == 'docs.google.com') {
        return http.Response('unavailable', 503);
      }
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

    final result = await service.fetchHistory(today: DateTime(2026, 12, 5));

    expect(result.sourceName, 'SELAE');
    expect(result.draws.map((draw) => draw.id), ['newer', 'older']);
  });

  test('reports a SelaeException when all online sources fail', () async {
    final service = SelaeService(
      client: MockClient((_) async => http.Response('blocked', 403)),
    );
    addTearDown(service.close);

    await expectLater(
      service.fetchHistory(today: DateTime(2026, 12, 5)),
      throwsA(isA<SelaeException>()),
    );
  });

  test('bundled history CSV asset parses cleanly with zero errors', () async {
    final csv = await File('assets/gordo_history.csv').readAsString();
    final draws = const DrawImportParser().parse(csv);

    expect(draws.length, greaterThan(1000));
    expect(draws.first.combination.numbers, hasLength(5));
  });
}
