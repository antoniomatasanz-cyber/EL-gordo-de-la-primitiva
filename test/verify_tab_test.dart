import 'package:flutter_test/flutter_test.dart';
import 'package:gordo_simple_pro/screens/home_screen.dart';
import 'package:gordo_simple_pro/services/selae_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  String csvDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  testWidgets('verify tab checks saved combinations against draws after saving', (
    tester,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    SharedPreferences.setMockInitialValues({
      'gordo_simple_saved_combinations':
          '[{"numbers":[1,2,3,4,5],"clave":7,"strategy":"Manual",'
          '"createdAt":"${yesterday.toIso8601String()}"}]',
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
              '${csvDate(yesterday)},1,2,3,4,5,7\n'
              '${csvDate(today.add(const Duration(days: 5)))},1,2,3,9,10,7\n'
              '${csvDate(today.add(const Duration(days: 10)))},1,20,21,22,23,3\n',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Verificar'));
    await tester.pumpAndSettle();

    // The draw from the saving day is not counted: only later draws.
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
