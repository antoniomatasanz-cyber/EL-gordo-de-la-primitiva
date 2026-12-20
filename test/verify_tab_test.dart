import 'package:flutter_test/flutter_test.dart';
import 'package:gordo_simple_pro/screens/home_screen.dart';
import 'package:gordo_simple_pro/services/selae_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('verify tab checks saved combinations against future draws', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'gordo_simple_saved_combinations':
          '[{"numbers":[1,2,3,4,5],"clave":7,"strategy":"Manual",'
          '"createdAt":"2026-02-01T00:00:00.000"}]',
    });

    final service = SelaeService(
      client: MockClient((_) async => http.Response('offline', 503)),
    );
    addTearDown(service.close);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          service: service,
          bundledHistoryLoader: () async =>
              'FECHA,COMB. GANADORA,,,,,CLAVE / R\n'
              '01/02/2026,1,2,3,4,5,7\n'
              '05/02/2026,1,2,3,9,10,7\n'
              '10/02/2026,1,20,21,22,23,3\n',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Verificar'));
    await tester.pumpAndSettle();

    // The draw on the same day as the saved combination is not counted.
    expect(
      find.textContaining('Revisados 2 sorteos posteriores al guardado.'),
      findsOneWidget,
    );
    expect(find.text('3/5 números'), findsOneWidget);
    expect(find.text('1/5 números'), findsOneWidget);
    expect(find.text('Clave'), findsOneWidget);
  });

  testWidgets('verify tab asks to save combinations when there are none', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    final service = SelaeService(
      client: MockClient((_) async => http.Response('offline', 503)),
    );
    addTearDown(service.close);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          service: service,
          bundledHistoryLoader: () async =>
              'FECHA,COMB. GANADORA,,,,,CLAVE / R\n'
              '05/02/2026,1,2,3,9,10,7\n',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Verificar'));
    await tester.pumpAndSettle();

    expect(
      find.text('Aún no tienes combinaciones guardadas para verificar.'),
      findsOneWidget,
    );
  });
}
