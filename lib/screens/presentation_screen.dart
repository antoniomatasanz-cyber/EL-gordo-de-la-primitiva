import 'package:material_ui/material_ui.dart';

class PresentationScreen extends StatelessWidget {
  final Widget nextScreen;

  const PresentationScreen({
    super.key,
    required this.nextScreen,
  });

  @override
  Widget build(BuildContext context) {
    const burgundy = Color(0xFF8B2433);
    const gold = Color(0xFFC79A34);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F0),
      appBar: AppBar(
        title: const Text('GordoSimple Pro'),
        backgroundColor: burgundy,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.casino, size: 64, color: burgundy),
            const SizedBox(height: 16),
            const Text(
              'Bienvenido a GordoSimple Pro',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'Consulta estadísticas, gestiona tu historial y genera combinaciones de El Gordo de la Primitiva (5 números del 1 al 54 y clave del 0 al 9) solo cuando tú lo decidas.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: burgundy,
                foregroundColor: Colors.white,
                side: const BorderSide(color: gold, width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => nextScreen),
                );
              },
              child: const Text('Continuar al generador'),
            ),
          ],
        ),
      ),
    );
  }
}
