import 'package:flutter/material.dart'; // cámbialo a 'package:material_ui/material_ui.dart' si es el paquete que usas
import 'presentation_screen.dart';
// TODO: importa aquí tu pantalla principal real, por ejemplo:
// import 'home_screen.dart';

class PinGate extends StatefulWidget {
  const PinGate({super.key});

  @override
  State<PinGate> createState() => _PinGateState();
}

class _PinGateState extends State<PinGate> {
  final TextEditingController _pinController = TextEditingController();
  String? _errorText;

  // Cambia o conecta esto con tu SecurePinStore / biometría actual
  static const String _pinCorrecto = '1234';

  void _validarPin() {
    final pinIngresado = _pinController.text.trim();

    if (pinIngresado == _pinCorrecto) {
      setState(() {
        _errorText = null;
      });

      // PASO 2: Navega a PresentationScreen pasando tu pantalla principal en nextScreen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const PresentationScreen(
            // Sustituye PlaceholderHomeScreen por el widget de tu pantalla principal
            nextScreen: _PlaceholderHomeScreen(),
          ),
        ),
      );
    } else {
      setState(() {
        _errorText = 'PIN incorrecto. Inténtalo de nuevo.';
      });
    }
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const burgundy = Color(0xFF8B2433);
    const gold = Color(0xFFC79A34);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F0),
      appBar: AppBar(
        title: const Text('Acceso — GordoSimple Pro'),
        backgroundColor: burgundy,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.lock_outline, size: 56, color: burgundy),
            const SizedBox(height: 16),
            const Text(
              'Introduce tu PIN',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                hintText: 'PIN (4 a 6 cifras)',
                errorText: _errorText,
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => _validarPin(),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: burgundy,
                foregroundColor: Colors.white,
                side: const BorderSide(color: gold, width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _validarPin,
              child: const Text('Desbloquear'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceholderHomeScreen extends StatelessWidget {
  const _PlaceholderHomeScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pantalla Principal')),
      body: const Center(
        child: Text(
          'Reemplaza _PlaceholderHomeScreen por tu pantalla principal (sin generar al abrir).',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
