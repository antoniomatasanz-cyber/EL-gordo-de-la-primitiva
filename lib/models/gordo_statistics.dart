import 'gordo_draw.dart';

enum HistoryPeriod {
  oneMonth,
  threeMonths,
  sixMonths,
  oneYear,
  full,
}

class GordoStatistics {
  GordoStatistics._({
    required this.drawCount,
    required this.numberCounts,
    required this.claveCounts,
  });

  final int drawCount;
  final Map<int, int> numberCounts;
  final Map<int, int> claveCounts;

  factory GordoStatistics.fromDraws(List<GordoDraw> draws) {
    final numberCounts = {
      for (var number = 1; number <= 54; number++) number: 0,
    };
    final claveCounts = {for (var clave = 0; clave <= 9; clave++) clave: 0};

    for (final draw in draws) {
      for (final number in draw.combination.numbers) {
        numberCounts.update(number, (count) => count + 1);
      }
      claveCounts.update(draw.combination.clave, (count) => count + 1);
    }

    return GordoStatistics._(
      drawCount: draws.length,
      numberCounts: Map.unmodifiable(numberCounts),
      claveCounts: Map.unmodifiable(claveCounts),
    );
  }

  static List<GordoDraw> filterByPeriod(
    List<GordoDraw> draws,
    HistoryPeriod period, {
    DateTime? today,
  }) {
    if (period == HistoryPeriod.full) {
      return [...draws]..sort((left, right) => right.date.compareTo(left.date));
    }
    final end = today ?? DateTime.now();
    final start = switch (period) {
      HistoryPeriod.oneMonth => DateTime(end.year, end.month - 1, end.day),
      HistoryPeriod.threeMonths => DateTime(end.year, end.month - 3, end.day),
      HistoryPeriod.sixMonths => DateTime(end.year, end.month - 6, end.day),
      HistoryPeriod.oneYear => DateTime(end.year - 1, end.month, end.day),
      HistoryPeriod.full => DateTime(1970),
    };
    final endExclusive = DateTime(end.year, end.month, end.day + 1);
    return draws
        .where(
          (draw) =>
              !draw.date.isBefore(start) && draw.date.isBefore(endExclusive),
        )
        .toList()
      ..sort((left, right) => right.date.compareTo(left.date));
  }

  static List<GordoDraw> lastYear(List<GordoDraw> draws, {DateTime? today}) =>
      filterByPeriod(draws, HistoryPeriod.oneYear, today: today);

  List<MapEntry<int, int>> mostFrequentNumbers({int limit = 20}) =>
      _rank(numberCounts, descending: true, limit: limit);

  List<MapEntry<int, int>> leastFrequentNumbers({int limit = 20}) =>
      _rank(numberCounts, descending: false, limit: limit);

  List<MapEntry<int, int>> mostFrequentClaves({int limit = 5}) =>
      _rank(claveCounts, descending: true, limit: limit);

  List<MapEntry<int, int>> leastFrequentClaves({int limit = 5}) =>
      _rank(claveCounts, descending: false, limit: limit);

  static List<MapEntry<int, int>> _rank(
    Map<int, int> counts, {
    required bool descending,
    required int limit,
  }) {
    final ranked = counts.entries.toList()
      ..sort((left, right) {
        final byCount = descending
            ? right.value.compareTo(left.value)
            : left.value.compareTo(right.value);
        return byCount == 0 ? left.key.compareTo(right.key) : byCount;
      });
    return ranked.take(limit).toList();
  }
}
