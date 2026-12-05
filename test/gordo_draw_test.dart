import 'package:flutter_test/flutter_test.dart';
import 'package:gordo_simple_pro/models/gordo_draw.dart';

void main() {
  test('parses a SELAE result, date, five numbers and key', () {
    final draw = GordoDraw.fromSelaeJson({
      'game_id': 'ELGR',
      'id_sorteo': '1325205041',
      'fecha_sorteo': '2026-10-11 21:42:00',
      'combinacion': '05 - 27 - 43 - 49 - 52 R(4)',
    });

    expect(draw.id, '1325205041');
    expect(draw.formattedDate, '11/10/2026');
    expect(draw.combination.numbers, [5, 27, 43, 49, 52]);
    expect(draw.combination.clave, 4);
  });

  test('rejects a result for a different game', () {
    expect(
      () => GordoDraw.fromSelaeJson({
        'game_id': 'LAPR',
        'fecha_sorteo': '2026-10-11 21:42:00',
        'combinacion': '05 - 27 - 43 - 49 - 52 R(4)',
      }),
      throwsFormatException,
    );
  });
}
