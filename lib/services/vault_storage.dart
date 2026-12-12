/// Storage backend for the encrypted vault payload.
///
/// The mobile build writes a file in the app support directory; the web build
/// writes to the browser's localStorage. Both only ever see the encrypted
/// envelope produced by [EncryptionService].
abstract class VaultStorage {
  Future<String?> read();

  Future<void> write(String data);
}
