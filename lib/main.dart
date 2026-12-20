import 'package:material_ui/material_ui.dart';

import 'screens/biometric_gate.dart';

void main() {
  runApp(const GordoSimpleApp());
}

class GordoSimpleApp extends StatelessWidget {
  const GordoSimpleApp({super.key});

  @override
  Widget build(BuildContext context) {
    const burgundy = Color(0xFF8B2433);
    return MaterialApp(
      title: 'GordoSimple Pro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: burgundy,
          primary: burgundy,
          secondary: const Color(0xFFC79A34),
        ),
        scaffoldBackgroundColor: const Color(0xFFF9F6F0),
        useMaterial3: true,
      ),
      home: BiometricGate(),
    );
  }
}
