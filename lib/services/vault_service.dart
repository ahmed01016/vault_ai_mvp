import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../models/password_entry.dart';
import 'encryption_service.dart';
import 'vault_storage.dart';
import 'vault_storage_factory.dart';

class VaultService {
  final _encryption = EncryptionService();
  final _uuid = const Uuid();
  final VaultStorage _storage = createVaultStorage();
  final List<PasswordEntry> entries = [];

  Future<void> load() async {
    final encrypted = await _storage.read();
    if (encrypted == null || encrypted.isEmpty) return;
    final clear = await _encryption.decrypt(encrypted);
    final decoded = jsonDecode(clear) as List<dynamic>;
    entries
      ..clear()
      ..addAll(decoded.map((item) =>
          PasswordEntry.fromJson(item as Map<String, dynamic>)));
  }

  Future<void> save() async {
    final payload = jsonEncode(entries.map((e) => e.toJson()).toList());
    final encrypted = await _encryption.encrypt(payload);
    await _storage.write(encrypted);
  }

  Future<void> add({
    required String title,
    required String username,
    required String password,
    required String website,
  }) async {
    entries.add(PasswordEntry(
      id: _uuid.v4(),
      title: title,
      username: username,
      password: password,
      website: website,
    ));
    await save();
  }

  Future<void> delete(String id) async {
    entries.removeWhere((entry) => entry.id == id);
    await save();
  }
}
