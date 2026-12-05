import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gordo_simple_pro/models/gordo_combination.dart';

void main() {
  test('sorts numbers and keeps zero as a valid key', () {
    final combination = GordoCombination(
      numbers: [52, 4, 17, 1, 33],
      clave: 0,
    );

    expect(combination.numbers, [1, 4, 17, 33, 52]);
    expect(combination.clave, 0);
  });

  test('generates five unique numbers in the official ranges', () {
    final random = Random(42);

    for (var index = 0; index < 100; index++) {
      final combination = GordoCombination.random(random);
      expect(combination.numbers, hasLength(5));
      expect(combination.numbers.toSet(), hasLength(5));
      expect(combination.numbers.every((number) => number >= 1 && number <= 54),
          isTrue);
      expect(combination.clave, inInclusiveRange(0, 9));
    }
  });

  test('rejects repeated or out-of-range numbers and invalid keys', () {
    expect(
      () => GordoCombination(numbers: [1, 1, 2, 3, 4], clave: 0),
      throwsArgumentError,
    );
    expect(
      () => GordoCombination(numbers: [0, 2, 3, 4, 5], clave: 0),
      throwsArgumentError,
    );
    expect(
      () => GordoCombination(numbers: [1, 2, 3, 4, 5], clave: 10),
      throwsArgumentError,
    );
  });
}
