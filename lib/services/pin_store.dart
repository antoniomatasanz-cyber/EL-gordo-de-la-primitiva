import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class PinStore {
  Future<String?> readPin();
  Future<void> savePin(String pin);
}

class SecurePinStore implements PinStore {
  const SecurePinStore() : _storage = const FlutterSecureStorage();

  static const _pinKey = 'gordo_simple_pin';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> readPin() => _storage.read(key: _pinKey);

  @override
  Future<void> savePin(String pin) =>
      _storage.write(key: _pinKey, value: pin);
}
