import 'dart:math';

class GordoCombination {
  GordoCombination({required List<int> numbers, required this.clave})
      : numbers = List.unmodifiable(_validateAndSort(numbers, clave));

  final List<int> numbers;
  final int clave;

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

  factory GordoCombination.random([Random? random]) {
    final generator = random ?? Random();
    final selected = <int>{};
    while (selected.length < 5) {
      selected.add(generator.nextInt(54) + 1);
    }
    return GordoCombination(
      numbers: selected.toList(),
      clave: generator.nextInt(10),
    );
  }

  factory GordoCombination.fromJson(Map<String, dynamic> json) {
    final rawNumbers = json['numbers'];
    final rawClave = json['clave'];
    if (rawNumbers is! List ||
        rawNumbers.any((value) => value is! int) ||
        rawClave is! int) {
      throw const FormatException('Formato de combinación guardada no válido.');
    }
    return GordoCombination(
      numbers: rawNumbers.cast<int>(),
      clave: rawClave,
    );
  }

  Map<String, Object> toJson() => {
        'numbers': numbers,
        'clave': clave,
      };

  String get key => '${numbers.join(',')}:$clave';

  @override
  bool operator ==(Object other) =>
      other is GordoCombination && other.key == key;

  @override
  int get hashCode => key.hashCode;
}
