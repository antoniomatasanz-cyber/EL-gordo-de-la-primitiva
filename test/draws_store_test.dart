import 'package:flutter_test/flutter_test.dart';
import 'package:gordo_simple_pro/models/gordo_combination.dart';
import 'package:gordo_simple_pro/models/gordo_draw.dart';
import 'package:gordo_simple_pro/services/draws_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('persists imported draws and merges duplicate dates', () async {
    final store = DrawsStore();
    final draw = GordoDraw(
      id: 'first',
      date: DateTime(2026, 10, 11),
      combination: GordoCombination(numbers: [5, 27, 43, 49, 52], clave: 4),
    );
    final duplicate = GordoDraw(
      id: 'second',
      date: DateTime(2026, 10, 11),
      combination: GordoCombination(numbers: [1, 2, 3, 4, 5], clave: 0),
    );

    await store.merge([draw]);
    final merged = await store.merge([duplicate]);
    final loaded = await store.load();

    expect(merged, hasLength(1));
    expect(loaded.single.id, 'second');
    expect(loaded.single.combination.clave, 0);
  });
}
