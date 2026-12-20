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
    'shows hot/cold counts on Generar and bundled history on Historial offline',
    (tester) async {
      final service = SelaeService(
        client: MockClient((_) async => http.Response('offline', 503)),
      );
      addTearDown(service.close);

      final now = DateTime.now();
      final recentDate = DateTime(
        now.year,
        now.month,
        now.day > 1 ? now.day - 1 : 1,
      );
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

      await tester.tap(find.text('Generar combinación al azar'));
      await tester.pumpAndSettle();

      // Combination card shows draw counts for generated numbers.
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              ((widget.data?.contains('veces') ?? false) ||
                  (widget.data?.contains('1 vez') ?? false)),
        ),
        findsWidgets,
      );

      // Scroll down on Generar to verify the hot/cold summary section.
      await tester.scrollUntilVisible(
        find.text('Números calientes y fríos'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Números calientes y fríos'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Calientes y fríos · 1 sorteos'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('Calientes y fríos · 1 sorteos'), findsOneWidget);
      expect(find.textContaining('Números calientes'), findsWidgets);
      expect(find.textContaining('Números fríos'), findsWidgets);
      expect(find.text('1 vez'), findsWidgets);

      await tester.scrollUntilVisible(
        find.text('Generar combinación al azar'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Generar combinación al azar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Historial'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Historial'), findsWidgets);
      expect(find.text('Pegar CSV o JSON'), findsNothing);

      expect(find.text('Todo'), findsNothing);

      await tester.tap(find.text('1 año'));
      await tester.pumpAndSettle();

      expect(find.text('Historial (Último año)'), findsOneWidget);
    },
  );

  testWidgets(
    'strategy selector and manual picker show statistics while choosing',
    (tester) async {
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

      expect(find.text('Aleatoria'), findsWidgets);
      expect(find.text('Calientes'), findsWidgets);
      expect(find.text('Frías'), findsWidgets);
      expect(find.text('Mixta'), findsWidgets);

      await tester.tap(find.text('Mixta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Generar combinación mixta'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Elegir mis números'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Elegir mis números'));
      await tester.pumpAndSettle();

      expect(find.textContaining('vcs'), findsWidgets);
      expect(find.text('Elige tus números y clave'), findsOneWidget);
    },
  );

  testWidgets('clear button resets the current combination', (tester) async {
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
              '10/02/2026,1,2,3,4,5,1\n',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Generar combinación al azar'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Vaciar generador').first,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vaciar generador').first);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.textContaining('No hay ninguna combinación'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('No hay ninguna combinación generada todavía'),
      findsOneWidget,
    );
  });
}
