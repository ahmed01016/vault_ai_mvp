import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// One AES-256-GCM blob (nonce + ciphertext + MAC) as it sits in the envelope.
class EncBlob {
  const EncBlob({required this.nonce, required this.ct, required this.mac});

  final String nonce;
  final String ct;
  final String mac;

  Map<String, dynamic> toJson() => {'n': nonce, 'c': ct, 'm': mac};

  factory EncBlob.fromJson(Map<String, dynamic> json) => EncBlob(
    nonce: json['n'] as String,
    ct: json['c'] as String,
    mac: json['m'] as String,
  );
}

/// AAD strings keep the three blobs from being swapped for one another.
const String aadVerifier = 'vault-ai:verifier:v2';
const String aadWrappedKey = 'vault-ai:dek:v2';
const String aadVaultData = 'vault-ai:data:v2';

/// PBKDF2-HMAC-SHA256 parameters plus the three blobs of the on-disk envelope.
///
/// Nothing secret is stored: only the salt, the iteration count, a verifier
/// blob (a fixed string encrypted under the derived key), the vault data key
/// wrapped under that same derived key, and the vault payload encrypted under
/// the data key.
class VaultEnvelope {
  VaultEnvelope({
    required this.iterations,
    required this.salt,
    required this.verifier,
    required this.wrappedKey,
    required this.data,
    this.createdAt,
    this.updatedAt,
  });

  static const String format = 'vault_ai.enc.v2';
  static const int defaultIterations = 300000;

  final int iterations;
  final String salt;
  final EncBlob verifier;
  final EncBlob wrappedKey;
  final EncBlob data;
  final String? createdAt;
  final String? updatedAt;

  Map<String, dynamic> toJson() => {
    'format': format,
    'kdf': {'algo': 'pbkdf2-hmac-sha256', 'iterations': iterations, 'salt': salt},
    'verifier': verifier.toJson(),
    'wrappedKey': wrappedKey.toJson(),
    'data': data.toJson(),
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };

  String encode() => jsonEncode(toJson());

  factory VaultEnvelope.fromJson(Map<String, dynamic> json) {
    if (json['format'] != format) {
      throw const FormatException('Not a Vault AI v2 envelope');
    }
    final kdf = (json['kdf'] as Map).cast<String, dynamic>();
    return VaultEnvelope(
      iterations: (kdf['iterations'] as num).toInt(),
      salt: kdf['salt'] as String,
      verifier: EncBlob.fromJson((json['verifier'] as Map).cast<String, dynamic>()),
      wrappedKey: EncBlob.fromJson((json['wrappedKey'] as Map).cast<String, dynamic>()),
      data: EncBlob.fromJson((json['data'] as Map).cast<String, dynamic>()),
      createdAt: json['createdAt'] as String?,
      updatedAt: json['updatedAt'] as String?,
    );
  }

  static VaultEnvelope decode(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) throw const FormatException('Envelope is not an object');
    return VaultEnvelope.fromJson(decoded.cast<String, dynamic>());
  }
}

class WrongPasswordException implements Exception {
  const WrongPasswordException();
  @override
  String toString() => 'WrongPasswordException';
}

/// AES-256-GCM + PBKDF2-HMAC-SHA256 helpers.
///
/// The KDF goes through `BrowserCryptography`, which is backed by WebCrypto in
/// browsers and by the pure-Dart implementation everywhere else, so the same
/// parameters produce the same key on every platform.
class VaultCrypto {
  static final AesGcm _cipher = AesGcm.with256bits();
  static final BrowserCryptography _browser = BrowserCryptography();
  static final Random _random = Random.secure();

  static List<int> randomBytes(int length) =>
      Uint8List.fromList(List<int>.generate(length, (_) => _random.nextInt(256)));

  static String randomToken(int bytes) => base64Encode(randomBytes(bytes));

  /// Derives the 32-byte key-encryption-key from the master password.
  static Future<SecretKey> deriveKek(
    String password, {
    required List<int> salt,
    required int iterations,
  }) async {
    final pbkdf2 = _browser.pbkdf2(
      macAlgorithm: _browser.hmac(Sha256()),
      iterations: iterations,
      bits: 256,
    );
    return pbkdf2.deriveKeyFromPassword(password: password, nonce: salt);
  }

  static Future<EncBlob> seal(SecretKey key, List<int> clear, String aad) async {
    final box = await _cipher.encrypt(clear, secretKey: key, aad: utf8.encode(aad));
    return EncBlob(
      nonce: base64Encode(box.nonce),
      ct: base64Encode(box.cipherText),
      mac: base64Encode(box.mac.bytes),
    );
  }

  static Future<List<int>> open(SecretKey key, EncBlob blob, String aad) async {
    final box = SecretBox(
      base64Decode(blob.ct),
      nonce: base64Decode(blob.nonce),
      mac: Mac(base64Decode(blob.mac)),
    );
    try {
      return await _cipher.decrypt(box, secretKey: key, aad: utf8.encode(aad));
    } on SecretBoxAuthenticationError {
      throw const WrongPasswordException();
    }
  }

  /// Creates a brand new envelope: fresh salt, fresh data key, encrypted
  /// payload, and a verifier that lets us tell a wrong password from a corrupt
  /// file without touching the payload.
  static Future<VaultEnvelope> create({
    required String password,
    required String payload,
    int iterations = VaultEnvelope.defaultIterations,
    List<int>? dataKeyBytes,
  }) async {
    final salt = randomBytes(16);
    final kek = await deriveKek(password, salt: salt, iterations: iterations);
    final dek = SecretKey(dataKeyBytes ?? randomBytes(32));
    final now = DateTime.now().toUtc().toIso8601String();

    final verifier = await seal(kek, utf8.encode('vault-ai-verifier'), aadVerifier);
    final wrapped = await seal(kek, await dek.extractBytes(), aadWrappedKey);
    final data = await seal(dek, utf8.encode(payload), aadVaultData);

    return VaultEnvelope(
      iterations: iterations,
      salt: base64Encode(salt),
      verifier: verifier,
      wrappedKey: wrapped,
      data: data,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Re-derives the data key from the master password. Throws
  /// [WrongPasswordException] when the password does not open the verifier.
  static Future<SecretKey> unlock(VaultEnvelope envelope, String password) async {
    final kek = await deriveKek(
      password,
      salt: base64Decode(envelope.salt),
      iterations: envelope.iterations,
    );
    await open(kek, envelope.verifier, aadVerifier);
    final dekBytes = await open(kek, envelope.wrappedKey, aadWrappedKey);
    return SecretKey(dekBytes);
  }

  static Future<String> readPayload(VaultEnvelope envelope, SecretKey dek) async {
    final clear = await open(dek, envelope.data, aadVaultData);
    return utf8.decode(clear);
  }

  /// Re-encrypts the payload with a fresh data key under a new master password.
  static Future<VaultEnvelope> reencrypt({
    required VaultEnvelope envelope,
    required SecretKey dek,
    required String newPassword,
    required String payload,
  }) async {
    final salt = randomBytes(16);
    final kek = await deriveKek(newPassword, salt: salt, iterations: envelope.iterations);
    final newDek = SecretKey(randomBytes(32));

    final verifier = await seal(kek, utf8.encode('vault-ai-verifier'), aadVerifier);
    final wrapped = await seal(kek, await newDek.extractBytes(), aadWrappedKey);
    final data = await seal(newDek, utf8.encode(payload), aadVaultData);

    return VaultEnvelope(
      iterations: envelope.iterations,
      salt: base64Encode(salt),
      verifier: verifier,
      wrappedKey: wrapped,
      data: data,
      createdAt: envelope.createdAt,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
  }

  /// Replaces the payload under the same password and data key (used for
  /// ordinary saves).
  static Future<VaultEnvelope> rewriteData({
    required VaultEnvelope envelope,
    required SecretKey dek,
    required String payload,
  }) async {
    final data = await seal(dek, utf8.encode(payload), aadVaultData);
    return VaultEnvelope(
      iterations: envelope.iterations,
      salt: envelope.salt,
      verifier: envelope.verifier,
      wrappedKey: envelope.wrappedKey,
      data: data,
      createdAt: envelope.createdAt,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
  }

  /// Old builds stored one AES-GCM blob with the data key kept by
  /// flutter_secure_storage. This reads such a blob with an explicit key.
  static Future<String> openLegacy(String raw, List<int> dataKey) async {
    final map = (jsonDecode(raw) as Map).cast<String, dynamic>();
    final blob = EncBlob(
      nonce: map['nonce'] as String,
      ct: map['cipherText'] as String,
      mac: map['mac'] as String,
    );
    final clear = await open(SecretKey(dataKey), blob, '');
    return utf8.decode(clear);
  }
}
