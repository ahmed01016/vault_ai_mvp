import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'vault_storage.dart';

VaultStorage createVaultStorage() => IoVaultStorage();

/// Mobile/desktop backend: an encrypted file in the application support
/// directory, written atomically through a temporary file.
class IoVaultStorage implements VaultStorage {
  Future<File> get _vaultFile async {
    final directory = await getApplicationSupportDirectory();
    return File('${directory.path}/vault_ai.dat');
  }

  @override
  Future<String?> read() async {
    final file = await _vaultFile;
    if (!await file.exists()) return null;
    return file.readAsString();
  }

  @override
  Future<void> write(String data) async {
    final file = await _vaultFile;
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(data, flush: true);
    await temp.rename(file.path);
  }
}
