import 'dart:math';

import 'gordo_statistics.dart';

class GordoCombination {
  GordoCombination({
    required List<int> numbers,
    required this.clave,
    this.strategy,
    this.createdAt,
    this.savedNumberCounts,
    this.savedClaveCount,
  }) : numbers = List.unmodifiable(_validateAndSort(numbers, clave));

  final List<int> numbers;
  final int clave;
  final String? strategy;
  final DateTime? createdAt;
  final Map<int, int>? savedNumberCounts;
  final int? savedClaveCount;

  static List<int> _validateAndSort(List<int> numbers, int clave) {
    if (numbers.length != 5 ||
        numbers.toSet().length != 5 ||
        numbers.any((number) => number < 1 || number > 54)) {
      throw ArgumentError('La combinación debe tener cinco números únicos del 1 al 54.');
    }
    if (clave < 0 || clave > 9) {
      throw ArgumentError.value(clave, 'clave', 'Debe estar entre 0 y 9.');
    }
    return [...numbers]..sort();
  }

  GordoCombination withStats({
    required String strategy,
    required GordoStatistics? statistics,
  }) {
    final numCounts = statistics != null
        ? {for (final n in numbers) n: statistics.numberCounts[n] ?? 0}
        : savedNumberCounts;
    final clvCount = statistics?.claveCounts[clave] ?? savedClaveCount;

    return GordoCombination(
      numbers: numbers,
      clave: clave,
      strategy: this.strategy ?? strategy,
      createdAt: createdAt ?? DateTime.now(),
      savedNumberCounts: numCounts,
      savedClaveCount: clvCount,
    );
  }

  factory GordoCombination.random([Random? random]) {
    final generator = random ?? Random();
    final selected = <int>{};
    while (selected.length < 5) {
      selected.add(generator.nextInt(54) + 1);
    }
    return GordoCombination(
      numbers: selected.toList(),
      clave: generator.nextInt(10),
      strategy: 'Aleatoria',
      createdAt: DateTime.now(),
    );
  }

  factory GordoCombination.hot(GordoStatistics statistics, [Random? random]) {
    final generator = random ?? Random();
    final pool = statistics
        .mostFrequentNumbers(limit: 20)
        .map((e) => e.key)
        .toList();
    if (pool.length < 5) return GordoCombination.random(generator);
    final selected = <int>{};
    int attempts = 0;
    while (selected.length < 5 && attempts < 200) {
      attempts++;
      selected.add(pool[generator.nextInt(pool.length)]);
    }
    while (selected.length < 5) {
      selected.add(generator.nextInt(54) + 1);
    }
    final clavePool = statistics
        .mostFrequentClaves(limit: 5)
        .map((e) => e.key)
        .toList();
    final clave = clavePool.isNotEmpty
        ? clavePool[generator.nextInt(clavePool.length)]
        : generator.nextInt(10);
    return GordoCombination(
      numbers: selected.toList(),
      clave: clave,
      strategy: 'Caliente',
      createdAt: DateTime.now(),
    ).withStats(strategy: 'Caliente', statistics: statistics);
  }

  factory GordoCombination.cold(GordoStatistics statistics, [Random? random]) {
    final generator = random ?? Random();
    final pool = statistics
        .leastFrequentNumbers(limit: 20)
        .map((e) => e.key)
        .toList();
    if (pool.length < 5) return GordoCombination.random(generator);
    final selected = <int>{};
    int attempts = 0;
    while (selected.length < 5 && attempts < 200) {
      attempts++;
      selected.add(pool[generator.nextInt(pool.length)]);
    }
    while (selected.length < 5) {
      selected.add(generator.nextInt(54) + 1);
    }
    final clavePool = statistics
        .leastFrequentClaves(limit: 5)
        .map((e) => e.key)
        .toList();
    final clave = clavePool.isNotEmpty
        ? clavePool[generator.nextInt(clavePool.length)]
        : generator.nextInt(10);
    return GordoCombination(
      numbers: selected.toList(),
      clave: clave,
      strategy: 'Fría',
      createdAt: DateTime.now(),
    ).withStats(strategy: 'Fría', statistics: statistics);
  }

  factory GordoCombination.mixed(GordoStatistics statistics, [Random? random]) {
    final generator = random ?? Random();
    final hotPool = statistics
        .mostFrequentNumbers(limit: 20)
        .map((e) => e.key)
        .toList();
    final coldPool = statistics
        .leastFrequentNumbers(limit: 20)
        .map((e) => e.key)
        .toList();
    if (hotPool.length < 2 || coldPool.length < 2) {
      return GordoCombination.random(generator);
    }
    final selected = <int>{};
    final targetHot = 2 + generator.nextInt(2);
    int attempts = 0;
    while (selected.length < targetHot && attempts < 100) {
      attempts++;
      selected.add(hotPool[generator.nextInt(hotPool.length)]);
    }
    attempts = 0;
    while (selected.length < 5 && attempts < 100) {
      attempts++;
      selected.add(coldPool[generator.nextInt(coldPool.length)]);
    }
    while (selected.length < 5) {
      selected.add(generator.nextInt(54) + 1);
    }
    final clave = generator.nextInt(10);
    return GordoCombination(
      numbers: selected.toList(),
      clave: clave,
      strategy: 'Mixta',
      createdAt: DateTime.now(),
    ).withStats(strategy: 'Mixta', statistics: statistics);
  }

  factory GordoCombination.fromJson(Map<String, dynamic> json) {
    final rawNumbers = json['numbers'];
    final rawClave = json['clave'];
    if (rawNumbers is! List ||
        rawNumbers.any((value) => value is! int) ||
        rawClave is! int) {
      throw const FormatException('Formato de combinación guardada no válido.');
    }
    final strategy = json['strategy'] as String?;
    final rawCreatedAt = json['createdAt'] as String?;
    final createdAt =
        rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null;
    final rawCounts = json['savedNumberCounts'] as Map<String, dynamic>?;
    final savedNumberCounts = rawCounts?.map(
      (k, v) => MapEntry(int.parse(k), v as int),
    );
    final savedClaveCount = json['savedClaveCount'] as int?;

    return GordoCombination(
      numbers: rawNumbers.cast<int>(),
      clave: rawClave,
      strategy: strategy,
      createdAt: createdAt,
      savedNumberCounts: savedNumberCounts,
      savedClaveCount: savedClaveCount,
    );
  }

  Map<String, Object> toJson() => {
        'numbers': numbers,
        'clave': clave,
        if (strategy != null) 'strategy': strategy!,
        if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
        if (savedNumberCounts != null)
          'savedNumberCounts': savedNumberCounts!
              .map((k, v) => MapEntry(k.toString(), v)),
        if (savedClaveCount != null) 'savedClaveCount': savedClaveCount!,
      };

  String get key => '${numbers.join(',')}:$clave';

  @override
  bool operator ==(Object other) =>
      other is GordoCombination && other.key == key;

  @override
  int get hashCode => key.hashCode;
}
