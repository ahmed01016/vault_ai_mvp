import 'dart:html' as html;

import 'vault_storage.dart';

VaultStorage createVaultStorage() => WebVaultStorage();

/// Web backend: the same encrypted envelope, kept in localStorage.
///
/// Only ciphertext is stored; the data key lives in flutter_secure_storage,
/// which uses the browser's non-extractable WebCrypto keys on web.
class WebVaultStorage implements VaultStorage {
  static const _storageKey = 'vault_ai.dat.v1';

  @override
  Future<String?> read() async => html.window.localStorage[_storageKey];

  @override
  Future<void> write(String data) async {
    html.window.localStorage[_storageKey] = data;
  }
}
