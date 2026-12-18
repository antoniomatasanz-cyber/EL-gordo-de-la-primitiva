import 'package:flutter_test/flutter_test.dart';
import 'package:gordo_simple_pro/screens/home_screen.dart';
import 'package:gordo_simple_pro/services/selae_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpPickerAtPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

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
              '10/02/2026,1,2,3,4,5,1\n'
              '09/02/2026,1,2,3,4,6,2\n',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Elegir mis números'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elegir mis números'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'manual picker shows no layout overflow while selecting numbers',
    (tester) async {
      await pumpPickerAtPhoneSize(tester);

      for (final number in [1, 2, 3, 4, 5, 6]) {
        await tester.tap(find.text('$number').last, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'al pulsar $number');
      }
    },
  );

  testWidgets(
    'manual picker shows no layout overflow while choosing the clave',
    (tester) async {
      await pumpPickerAtPhoneSize(tester);

      for (final key in [0, 1, 2]) {
        await tester.tap(
          find.textContaining('$key (').first,
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'al pulsar clave $key');
      }
    },
  );

  testWidgets(
    'manual picker keeps the draft when closed and clears it after confirming',
    (tester) async {
      await pumpPickerAtPhoneSize(tester);

      for (final number in [7, 8, 9]) {
        await tester.tap(find.text('$number').last, warnIfMissed: false);
        await tester.pumpAndSettle();
      }
      expect(find.textContaining('Seleccionados: 3/5'), findsOneWidget);

      // Close without confirming.
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // Reopen: the draft must still be there.
      await tester.tap(find.text('Elegir mis números'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Seleccionados: 3/5'), findsOneWidget);

      // Add two more numbers and confirm.
      for (final number in [10, 11]) {
        await tester.tap(find.text('$number').last, warnIfMissed: false);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Usar esta combinación'));
      await tester.pumpAndSettle();

      // Reopen: the draft must be cleared after confirming.
      await tester.scrollUntilVisible(
        find.text('Elegir mis números'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Elegir mis números'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Seleccionados: 0/5'), findsOneWidget);
    },
  );
}
