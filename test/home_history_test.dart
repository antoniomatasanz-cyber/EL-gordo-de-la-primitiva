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

  testWidgets(
    'shows bundled history and statistics without error even when offline',
    (tester) async {
      final service = SelaeService(
        client: MockClient((_) async => http.Response('offline', 503)),
      );
      addTearDown(service.close);

      final now = DateTime.now();
      final recentDate = DateTime(now.year, now.month, now.day > 1 ? now.day - 1 : 1);
      final recentDateStr =
          '${recentDate.day.toString().padLeft(2, '0')}/'
          '${recentDate.month.toString().padLeft(2, '0')}/${recentDate.year}';

      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            service: service,
            bundledHistoryLoader: () async =>
                'FECHA,COMB. GANADORA,,,,,CLAVE / R\n'
                '$recentDateStr,15,23,24,41,45,7\n'
                '06/02/2005,34,42,47,48,51,5\n',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Historial'));
      await tester.pumpAndSettle();

      expect(find.text('Historial del último año'), findsOneWidget);
      expect(find.text('Frecuencias · 1 sorteos'), findsOneWidget);
      expect(find.text('Pegar CSV o JSON'), findsNothing);

      await tester.tap(find.text('Histórico completo'));
      await tester.pumpAndSettle();

      expect(find.text('Histórico completo'), findsNWidgets(2));
      expect(find.text('Frecuencias · 2 sorteos'), findsOneWidget);
    },
  );
}
