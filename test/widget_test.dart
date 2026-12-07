import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gordo_simple_pro/screens/pin_gate.dart';
import 'package:gordo_simple_pro/services/pin_store.dart';

class _MemoryPinStore implements PinStore {
  String? pin;

  @override
  Future<String?> readPin() async => pin;

  @override
  Future<void> savePin(String value) async {
    pin = value;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('shows welcome and creates a confirmed PIN', (tester) async {
    final pinStore = _MemoryPinStore();
    await tester.pumpWidget(
      MaterialApp(home: PinGate(pinStore: pinStore)),
    );
    await tester.pumpAndSettle();

    expect(find.text('GordoSimple Pro'), findsOneWidget);
    await tester.tap(find.text('Configurar PIN y continuar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('pin-entry')), '1234');
    await tester.enterText(
      find.byKey(const Key('pin-confirmation')),
      '4321',
    );
    await tester.tap(find.text('Guardar PIN y entrar'));
    await tester.pump();

    expect(find.text('Los PIN no coinciden.'), findsOneWidget);
    expect(pinStore.pin, isNull);

    await tester.enterText(
      find.byKey(const Key('pin-confirmation')),
      '1234',
    );
    await tester.tap(find.text('Guardar PIN y entrar'));
    await tester.pump();
    await tester.pump();

    expect(pinStore.pin, '1234');
    await tester.tap(find.text('Entrar a la Aplicación'));
    await tester.pumpAndSettle();
    expect(find.text('Tu combinación'), findsOneWidget);
    expect(find.text('Historial'), findsOneWidget);
    expect(find.text('Guardadas'), findsOneWidget);
  });

  testWidgets('requires saved PIN when the app is opened again',
      (tester) async {
    final pinStore = _MemoryPinStore()..pin = '4321';
    await tester.pumpWidget(
      MaterialApp(home: PinGate(pinStore: pinStore)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Introduce tu PIN'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('pin-entry')), '1111');
    await tester.tap(find.text('Entrar'));
    await tester.pump();

    expect(find.text('PIN incorrecto. Inténtalo de nuevo.'), findsOneWidget);
    expect(find.text('Tu combinación'), findsNothing);
  });
}
