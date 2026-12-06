import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/pin_store.dart';
import '../widgets/gordo_logo.dart';
import 'home_screen.dart';
import 'presentation_screen.dart';

class PinGate extends StatefulWidget {
  const PinGate({super.key, PinStore? pinStore})
      : pinStore = pinStore ?? const SecurePinStore();

  final PinStore pinStore;

  @override
  State<PinGate> createState() => _PinGateState();
}

class _PinGateState extends State<PinGate> with WidgetsBindingObserver {
  String? _pin;
  String? _loadError;
  bool _loading = true;
  bool _settingUp = false;
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadPin();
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
        _pin != null &&
        _unlocked) {
      setState(() => _unlocked = false);
    }
  }

  Future<void> _loadPin() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final pin = await widget.pinStore.readPin();
      if (!mounted) return;
      setState(() {
        _pin = pin;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'No se pudo comprobar el PIN: $error';
        _loading = false;
      });
    }
  }

  Future<bool> _savePin(String pin) async {
    await widget.pinStore.savePin(pin);
    if (!mounted) return false;
    setState(() {
      _pin = pin;
      _unlocked = true;
    });
    return true;
  }

  Future<bool> _verifyPin(String pin) async {
    if (pin != _pin) return false;
    setState(() => _unlocked = true);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_loadError != null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline, size: 52),
                  const SizedBox(height: 16),
                  Text(_loadError!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _loadPin,
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (_pin == null) {
      if (!_settingUp) {
        return _WelcomeScreen(
          onContinue: () => setState(() => _settingUp = true),
        );
      }
      return _PinForm(
        isSetup: true,
        onSubmit: _savePin,
        onBack: () => setState(() => _settingUp = false),
      );
    }

    if (!_unlocked) {
      return _PinForm(isSetup: false, onSubmit: _verifyPin);
    }
    return PresentationScreen(nextScreen: HomeScreen());
  }
}

class _WelcomeScreen extends StatelessWidget {
  const _WelcomeScreen({required this.onContinue});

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
                const GordoLogo(size: 148),
                const SizedBox(height: 20),
                Text(
                  'Tus combinaciones y resultados, en un solo lugar.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 28),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock_outline, color: Color(0xFF8B2433)),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Protege el acceso con un PIN personal.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onContinue,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Configurar PIN y continuar'),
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

class _PinForm extends StatefulWidget {
  const _PinForm({
    required this.isSetup,
    required this.onSubmit,
    this.onBack,
  });

  final bool isSetup;
  final Future<bool> Function(String pin) onSubmit;
  final VoidCallback? onBack;

  @override
  State<_PinForm> createState() => _PinFormState();
}

class _PinFormState extends State<_PinForm> {
  final _pinController = TextEditingController();
  final _confirmationController = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final pin = _pinController.text;
    if (!RegExp(r'^\d{4,6}$').hasMatch(pin)) {
      setState(() => _error = 'El PIN debe tener entre 4 y 6 cifras.');
      return;
    }
    if (widget.isSetup && pin != _confirmationController.text) {
      setState(() => _error = 'Los PIN no coinciden.');
      return;
    }

    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      final accepted = await widget.onSubmit(pin);
      if (!mounted) return;
      setState(() {
        _saving = false;
        if (!accepted) _error = 'PIN incorrecto. Inténtalo de nuevo.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'No se pudo guardar o comprobar el PIN: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSetup = widget.isSetup;
    return Scaffold(
      appBar: isSetup && widget.onBack != null
          ? AppBar(
              leading: IconButton(
                onPressed: widget.onBack,
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Volver',
              ),
            )
          : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const GordoLogo(size: 104),
                  const SizedBox(height: 24),
                  Text(
                    isSetup ? 'Crea tu PIN' : 'Introduce tu PIN',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    key: const Key('pin-entry'),
                    controller: _pinController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 6,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: const InputDecoration(
                      labelText: 'PIN de 4 a 6 cifras',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                    onSubmitted: (_) => _submit(),
                  ),
                  if (isSetup) ...[
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('pin-confirmation'),
                      controller: _confirmationController,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      maxLength: 6,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Confirma el PIN',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.verified_user_outlined),
                      ),
                      onSubmitted: (_) => _submit(),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _saving ? null : _submit,
                      child: Text(
                        _saving
                            ? 'Un momento...'
                            : isSetup
                                ? 'Guardar PIN y entrar'
                                : 'Entrar',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
