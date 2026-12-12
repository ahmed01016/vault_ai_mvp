import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Development bootstrap only. Production must add a master-password KDF,
/// key wrapping/recovery and a reviewed platform key-storage configuration.
class EncryptionService {
  static const _storage = FlutterSecureStorage();
  static const _keyName = 'vault_data_key_v1';
  static final _cipher = AesGcm.with256bits();

  Future<SecretKey> _loadOrCreateKey() async {
    final existing = await _storage.read(key: _keyName);
    if (existing != null) {
      return SecretKey(base64Decode(existing));
    }

    final random = Random.secure();
    final raw = List<int>.generate(32, (_) => random.nextInt(256));
    await _storage.write(key: _keyName, value: base64Encode(raw));
    return SecretKey(raw);
  }

  Future<String> encrypt(String plaintext) async {
    final key = await _loadOrCreateKey();
    final nonce = _cipher.newNonce();
    final box = await _cipher.encrypt(
      utf8.encode(plaintext),
      secretKey: key,
      nonce: nonce,
    );
    return jsonEncode({
      'v': 1,
      'nonce': base64Encode(box.nonce),
      'cipherText': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    });
  }

  Future<String> decrypt(String encoded) async {
    final data = jsonDecode(encoded) as Map<String, dynamic>;
    if (data['v'] != 1) throw const FormatException('Unsupported vault version');
    final box = SecretBox(
      base64Decode(data['cipherText'] as String),
      nonce: base64Decode(data['nonce'] as String),
      mac: Mac(base64Decode(data['mac'] as String)),
    );
    final clear = await _cipher.decrypt(
      box,
      secretKey: await _loadOrCreateKey(),
    );
    return utf8.decode(clear);
  }
}
