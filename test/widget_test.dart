import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_platform_interface/local_auth_platform_interface.dart'
    show AuthMessages;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gordo_simple_pro/screens/biometric_gate.dart';

class _FakeLocalAuth implements LocalAuthentication {
  _FakeLocalAuth({required this.available, required this.result});

  final bool available;
  final bool result;

  @override
  Future<bool> get canCheckBiometrics async => available;

  @override
  Future<bool> isDeviceSupported() async => available;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<AuthMessages>? authMessages,
    AuthenticationOptions? options,
  }) async => result;

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async =>
      available ? [BiometricType.fingerprint] : [];

  @override
  Future<bool> stopAuthentication() async => true;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('unlocks the app with a successful fingerprint', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BiometricGate(
          auth: _FakeLocalAuth(available: true, result: true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Entrar a la Aplicación'));
    await tester.pumpAndSettle();

    expect(find.text('Tu combinación'), findsOneWidget);
    expect(find.text('Historial'), findsOneWidget);
    expect(find.text('Guardadas'), findsOneWidget);
    expect(find.text('Verificar'), findsOneWidget);
  });

  testWidgets('stays locked when the fingerprint fails', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BiometricGate(
          auth: _FakeLocalAuth(available: true, result: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Desbloquear con huella'), findsOneWidget);
    expect(find.text('Tu combinación'), findsNothing);
  });

  testWidgets(
    'offers to continue without protection when there is no fingerprint',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: BiometricGate(
            auth: _FakeLocalAuth(available: false, result: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Este dispositivo no tiene huella configurada'),
        findsOneWidget,
      );

      await tester.tap(find.text('Continuar sin protección'));
      await tester.pumpAndSettle();

      expect(find.text('Entrar a la Aplicación'), findsOneWidget);
    },
  );
}
