import 'package:flutter_test/flutter_test.dart';
import 'package:gordo_simple_pro/models/gordo_combination.dart';
import 'package:gordo_simple_pro/models/gordo_draw.dart';
import 'package:gordo_simple_pro/models/gordo_statistics.dart';

void main() {
  test('counts numbers and claves and ranks the least frequent too', () {
    final draws = [
      GordoDraw(
        id: 'one',
        date: DateTime(2026, 10, 4),
        combination: GordoCombination(numbers: [1, 2, 3, 4, 5], clave: 0),
      ),
      GordoDraw(
        id: 'two',
        date: DateTime(2026, 10, 11),
        combination: GordoCombination(numbers: [1, 2, 6, 7, 8], clave: 1),
      ),
    ];

    final statistics = GordoStatistics.fromDraws(draws);

    expect(statistics.drawCount, 2);
    expect(statistics.numberCounts[1], 2);
    expect(statistics.claveCounts[0], 1);
    final mostFrequent = statistics.mostFrequentNumbers().first;
    final leastFrequent = statistics.leastFrequentNumbers().first;
    expect(mostFrequent.key, 1);
    expect(mostFrequent.value, 2);
    expect(leastFrequent.key, 9);
    expect(leastFrequent.value, 0);
  });

  test('keeps only draws in the trailing year', () {
    final draws = [
      GordoDraw(
        id: 'old',
        date: DateTime(2025, 12, 4),
        combination: GordoCombination(numbers: [1, 2, 3, 4, 5], clave: 0),
      ),
      GordoDraw(
        id: 'in-range',
        date: DateTime(2025, 12, 5),
        combination: GordoCombination(numbers: [6, 7, 8, 9, 10], clave: 1),
      ),
      GordoDraw(
        id: 'future',
        date: DateTime(2026, 12, 6),
        combination: GordoCombination(numbers: [11, 12, 13, 14, 15], clave: 2),
      ),
    ];

    final recent = GordoStatistics.lastYear(
      draws,
      today: DateTime(2026, 12, 5),
    );

    expect(recent.map((draw) => draw.id), ['in-range']);
  });
}
