import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

import '../crypto/vault_crypto.dart';
import '../models/password_entry.dart';
import 'kv_store.dart';

/// An opened vault: the envelope on disk, the data key in memory, and the
/// decrypted entries.
class UnlockedVault {
  UnlockedVault({required this.envelope, required this.dataKey, required this.entries});

  VaultEnvelope envelope;
  final SecretKey dataKey;
  final List<PasswordEntry> entries;
}

enum VaultPresence { none, legacy, current }

class VaultRepository {
  VaultRepository(this._store);

  final KeyValueStore _store;
  final _uuid = const Uuid();

  Future<VaultPresence> presence() async {
    final current = await _store.read(kEnvelopeKey);
    if (current != null && current.isNotEmpty) return VaultPresence.current;
    final legacy = await _store.read(kLegacyEnvelopeKey);
    if (legacy != null && legacy.isNotEmpty) return VaultPresence.legacy;
    return VaultPresence.none;
  }

  Future<VaultEnvelope?> readEnvelope() async {
    final raw = await _store.read(kEnvelopeKey);
    if (raw == null || raw.isEmpty) return null;
    return VaultEnvelope.decode(raw);
  }

  /// Stores a ciphertext envelope pulled from the cloud as this device's
  /// vault, so a fresh device can be unlocked with the master password
  /// instead of offering to create a new vault on top of the cloud copy.
  Future<bool> adoptRemoteEnvelope(String ciphertext) async {
    final trimmed = ciphertext.trim();
    try {
      VaultEnvelope.decode(trimmed);
    } catch (_) {
      return false;
    }
    await _store.write(kEnvelopeKey, trimmed);
    return true;
  }

  /// Opens an existing vault. Throws [WrongPasswordException] on a bad password.
  Future<UnlockedVault> unlock(String password) async {
    final envelope = await readEnvelope();
    if (envelope == null) throw const FormatException('No vault on this device');
    final dek = await VaultCrypto.unlock(envelope, password);
    final payload = await VaultCrypto.readPayload(envelope, dek);
    return UnlockedVault(envelope: envelope, dataKey: dek, entries: _decodeEntries(payload));
  }

  /// First run: builds the envelope, migrating an old password-less vault when
  /// one is present instead of dropping its entries.
  Future<UnlockedVault> createVault(String password) async {
    final state = await presence();
    List<PasswordEntry> entries = [];
    List<int>? legacyKey;

    if (state == VaultPresence.legacy) {
      final migrated = await _migrateLegacy();
      entries = migrated.entries;
      legacyKey = migrated.dataKey;
    }

    final envelope = await VaultCrypto.create(
      password: password,
      payload: _encodeEntries(entries),
      dataKeyBytes: legacyKey,
    );
    await _store.write(kEnvelopeKey, envelope.encode());
    if (state == VaultPresence.legacy) {
      await _store.delete(kLegacyEnvelopeKey);
    }
    return UnlockedVault(
      envelope: envelope,
      dataKey: await VaultCrypto.unlock(envelope, password),
      entries: entries,
    );
  }

  Future<void> persist(UnlockedVault vault) async {
    final envelope = await VaultCrypto.rewriteData(
      envelope: vault.envelope,
      dek: vault.dataKey,
      payload: _encodeEntries(vault.entries),
    );
    vault.envelope = envelope;
    await _store.write(kEnvelopeKey, envelope.encode());
  }

  /// Re-derives everything under a new master password: new salt, new data key,
  /// and the payload re-encrypted. Not just a hash swap.
  Future<UnlockedVault> changePassword(UnlockedVault vault, String newPassword) async {
    final envelope = await VaultCrypto.reencrypt(
      envelope: vault.envelope,
      dek: vault.dataKey,
      newPassword: newPassword,
      payload: _encodeEntries(vault.entries),
    );
    await _store.write(kEnvelopeKey, envelope.encode());
    final dek = await VaultCrypto.unlock(envelope, newPassword);
    return UnlockedVault(envelope: envelope, dataKey: dek, entries: vault.entries);
  }

  /// Opens a backup file with its own master password. Used by restore.
  Future<UnlockedVault> openBackup(String backupJson, String password) async {
    final envelope = VaultEnvelope.decode(backupJson.trim());
    final dek = await VaultCrypto.unlock(envelope, password);
    final payload = await VaultCrypto.readPayload(envelope, dek);
    return UnlockedVault(envelope: envelope, dataKey: dek, entries: _decodeEntries(payload));
  }

  /// Replaces the local vault with an opened backup, re-encrypted under the
  /// password the user is currently using.
  Future<UnlockedVault> adoptBackup(
    UnlockedVault backup, {
    required String currentPassword,
    List<PasswordEntry>? entriesOverride,
  }) async {
    final entries = entriesOverride ?? backup.entries;
    final envelope = await VaultCrypto.create(
      password: currentPassword,
      payload: _encodeEntries(entries),
    );
    await _store.write(kEnvelopeKey, envelope.encode());
    return UnlockedVault(
      envelope: envelope,
      dataKey: await VaultCrypto.unlock(envelope, currentPassword),
      entries: entries,
    );
  }

  String exportPayload(UnlockedVault vault) => vault.envelope.encode();

  PasswordEntry newEntry({
    required String title,
    required String username,
    required String password,
    required String website,
    required String notes,
    required EntryCategory category,
    bool favorite = false,
  }) {
    final now = DateTime.now();
    return PasswordEntry(
      id: _uuid.v4(),
      title: title,
      username: username,
      password: password,
      website: website,
      notes: notes,
      category: category,
      favorite: favorite,
      createdAt: now,
      updatedAt: now,
    );
  }

  String _encodeEntries(List<PasswordEntry> entries) =>
      jsonEncode(entries.map((e) => e.toJson()).toList());

  List<PasswordEntry> _decodeEntries(String payload) {
    if (payload.trim().isEmpty) return [];
    final decoded = jsonDecode(payload);
    if (decoded is! List) return [];
    return decoded
        .whereType<Map>()
        .map((item) => PasswordEntry.fromJson(item.cast<String, dynamic>()))
        .toList();
  }

  Future<_Migrated> _migrateLegacy() async {
    final raw = await _store.read(kLegacyEnvelopeKey);
    if (raw == null || raw.isEmpty) {
      throw const FormatException('Legacy vault payload is missing');
    }
    const secure = FlutterSecureStorage();
    String? keyB64;
    try {
      keyB64 = await secure.read(key: kLegacySecureKeyName);
    } catch (_) {
      keyB64 = null;
    }
    if (keyB64 == null || keyB64.isEmpty) {
      throw const FormatException('Legacy data key is missing');
    }
    final keyBytes = base64Decode(keyB64);
    final payload = await VaultCrypto.openLegacy(raw, keyBytes);
    final entries = _decodeEntries(payload);
    try {
      await secure.delete(key: kLegacySecureKeyName);
    } catch (_) {
      // Nothing to do: the data key is wrapped under the new master key now.
    }
    return _Migrated(entries, keyBytes);
  }
}

class _Migrated {
  _Migrated(this.entries, this.dataKey);

  final List<PasswordEntry> entries;
  final List<int> dataKey;
}
