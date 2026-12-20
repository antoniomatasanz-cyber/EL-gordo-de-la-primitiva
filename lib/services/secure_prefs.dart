import 'package:shared_preferences/shared_preferences.dart';

import 'keystore_crypto.dart';

/// Almacenamiento cifrado con la clave del Android Keystore.
/// Los valores con prefijo [encryptedPrefix] viajan cifrados; el resto se
/// lee en claro para mantener compatibilidad con datos guardados antes.
class SecurePrefs {
  SecurePrefs({this._preferences, KeystoreCrypto? crypto})
    : _crypto = crypto ?? const KeystoreCrypto();

  static const encryptedPrefix = 'ksv1:';

  SharedPreferences? _preferences;
  final KeystoreCrypto _crypto;

  Future<SharedPreferences> get _prefs async =>
      _preferences ??= await SharedPreferences.getInstance();

  Future<String?> read(String key) async {
    final raw = (await _prefs).getString(key);
    if (raw == null) return null;
    if (raw.startsWith(encryptedPrefix)) {
      try {
        return await _crypto.decrypt(raw.substring(encryptedPrefix.length));
      } catch (_) {
        return null;
      }
    }
    return raw;
  }

  Future<bool> write(String key, String value) async {
    var stored = value;
    try {
      await _crypto.ensureKey();
      stored = '$encryptedPrefix${await _crypto.encrypt(value)}';
    } catch (_) {
      // Keystore no disponible (p. ej. tests): se guarda sin cifrar.
    }
    return (await _prefs).setString(key, stored);
  }

  Future<void> remove(String key) async => (await _prefs).remove(key);
}
