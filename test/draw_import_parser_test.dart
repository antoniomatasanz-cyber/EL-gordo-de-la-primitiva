import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gordo_simple_pro/services/draw_import_parser.dart';

void main() {
  const parser = DrawImportParser();

  test('imports CSV rows and skips a header', () {
    final draws = parser.parse(
      'fecha;n1;n2;n3;n4;n5;clave\n'
      '2026-10-11;5;27;43;49;52;4\n',
    );

    expect(draws, hasLength(1));
    expect(draws.single.formattedDate, '11/10/2026');
    expect(draws.single.combination.numbers, [5, 27, 43, 49, 52]);
    expect(draws.single.combination.clave, 4);
  });

  test('imports the official SELAE JSON format', () {
    final draws = parser.parse(
      jsonEncode([
        {
          'game_id': 'ELGR',
          'fecha_sorteo': '2026-10-11 21:42:00',
          'combinacion': '05 - 27 - 43 - 49 - 52 R(4)',
        },
      ]),
    );

    expect(draws.single.combination.numbers, [5, 27, 43, 49, 52]);
    expect(draws.single.combination.clave, 4);
  });

  test('imports a date and official combination in two-column CSV', () {
    final draws = parser.parse(
      'fecha;combinacion\n'
      '11/10/2026;05 - 27 - 43 - 49 - 52 R(4)',
    );

    expect(draws.single.formattedDate, '11/10/2026');
    expect(draws.single.combination.clave, 4);
  });

  test('reports malformed CSV rows with their line number', () {
    expect(
      () => parser.parse('fecha;n1;n2;n3;n4;n5;clave\nbad;row'),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('Línea 2'),
        ),
      ),
    );
  });
}
