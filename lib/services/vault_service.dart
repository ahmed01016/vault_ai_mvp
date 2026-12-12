import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../models/password_entry.dart';
import 'encryption_service.dart';

class VaultService {
  final _encryption = EncryptionService();
  final _uuid = const Uuid();
  final List<PasswordEntry> entries = [];

  Future<File> get _vaultFile async {
    final directory = await getApplicationSupportDirectory();
    return File('${directory.path}/vault_ai.dat');
  }

  Future<void> load() async {
    final file = await _vaultFile;
    if (!await file.exists()) return;
    final encrypted = await file.readAsString();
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
    final file = await _vaultFile;
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(encrypted, flush: true);
    await temp.rename(file.path);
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
