import 'dart:io' show Platform;

import 'package:flutter/services.dart';

/// Cifrado AES/GCM con una clave generada en el Android Keystore.
/// La clave nunca sale del Keystore: solo el ciphertext viaja a Dart.
class KeystoreCrypto {
  const KeystoreCrypto({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('gordo_secure');

  final MethodChannel _channel;

  /// En tests no hay canal nativo: cifrar/des cifrar es identidad.
  static bool get _isTest => Platform.environment.containsKey('FLUTTER_TEST');

  Future<void> ensureKey() async {
    if (_isTest) return;
    await _channel.invokeMethod<void>('ensureKey');
  }

  Future<String> encrypt(String text) async {
    if (_isTest) return text;
    final payload = await _channel.invokeMethod<String>('encrypt', {
      'text': text,
    });
    if (payload == null) throw StateError('Keystore no devolvió ciphertext.');
    return payload;
  }

  Future<String> decrypt(String payload) async {
    if (_isTest) return payload;
    final text = await _channel.invokeMethod<String>('decrypt', {
      'payload': payload,
    });
    if (text == null) throw StateError('Keystore no devolvió el texto.');
    return text;
  }
}
