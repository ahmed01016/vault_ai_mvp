import 'vault_storage.dart';
import 'vault_storage_io.dart'
    if (dart.library.js_interop) 'vault_storage_web.dart'
    if (dart.library.html) 'vault_storage_web.dart' as impl;

VaultStorage createVaultStorage() => impl.createVaultStorage();
