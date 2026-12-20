import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/gordo_logo.dart';
import 'home_screen.dart';
import 'presentation_screen.dart';

class BiometricGate extends StatefulWidget {
  BiometricGate({super.key, LocalAuthentication? auth})
    : auth = auth ?? LocalAuthentication();

  final LocalAuthentication auth;

  @override
  State<BiometricGate> createState() => _BiometricGateState();
}

class _BiometricGateState extends State<BiometricGate>
    with WidgetsBindingObserver {
  bool _checking = true;
  bool _available = false;
  bool _unlocked = false;
  bool _authenticating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkAvailability();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.hidden ||
            state == AppLifecycleState.paused) &&
        _unlocked) {
      setState(() => _unlocked = false);
    }
  }

  Future<void> _checkAvailability() async {
    final canCheck = await widget.auth.canCheckBiometrics;
    final supported = await widget.auth.isDeviceSupported();
    if (!mounted) return;
    setState(() {
      _available = canCheck && supported;
      _checking = false;
    });
    if (_available) _authenticate();
  }

  Future<void> _authenticate() async {
    if (_authenticating) return;
    setState(() {
      _authenticating = true;
      _error = null;
    });
    try {
      final didAuthenticate = await widget.auth.authenticate(
        localizedReason: 'Verifica tu huella para abrir GordoSimple Pro',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          sensitiveTransaction: true,
        ),
      );
      if (!mounted) return;
      setState(() {
        _authenticating = false;
        if (didAuthenticate) {
          _unlocked = true;
        } else {
          _error = 'No se pudo verificar la huella. Inténtalo de nuevo.';
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _authenticating = false;
        _error = 'Error de huella: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_unlocked) {
      return PresentationScreen(nextScreen: HomeScreen());
    }
    if (!_available) {
      return _NoBiometricScreen(
        onContinue: () => setState(() => _unlocked = true),
      );
    }
    return _LockScreen(
      authenticating: _authenticating,
      error: _error,
      onUnlock: _authenticate,
    );
  }
}

class _LockScreen extends StatelessWidget {
  const _LockScreen({
    required this.authenticating,
    required this.error,
    required this.onUnlock,
  });

  final bool authenticating;
  final String? error;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const GordoLogo(size: 120, showTitle: false),
                const SizedBox(height: 20),
                Text(
                  'GordoSimple Pro',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 24),
                const Icon(
                  Icons.fingerprint,
                  size: 72,
                  color: Color(0xFF8B2433),
                ),
                const SizedBox(height: 16),
                Text(
                  'Acceso protegido con huella',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  'Usa tu huella dactilar para abrir tus combinaciones y resultados. '
                  'Los datos están cifrados con la clave del Keystore del dispositivo.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: authenticating ? null : onUnlock,
                    icon: const Icon(Icons.fingerprint),
                    label: Text(
                      authenticating
                          ? 'Verificando huella...'
                          : 'Desbloquear con huella',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoBiometricScreen extends StatelessWidget {
  const _NoBiometricScreen({required this.onContinue});

  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const GordoLogo(size: 120, showTitle: false),
                const SizedBox(height: 20),
                const Icon(Icons.fingerprint, size: 72, color: Colors.black54),
                const SizedBox(height: 16),
                Text(
                  'Este dispositivo no tiene huella configurada',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  'Configura una huella dactilar en los ajustes de Android para '
                  'proteger el acceso. Sin huella, la app se abrirá sin bloqueo.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: onContinue,
                    child: const Text('Continuar sin protección'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
