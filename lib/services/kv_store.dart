/// Minimal key/value storage so settings and the encrypted envelope live
/// somewhere durable on every platform.
abstract class KeyValueStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

const String kEnvelopeKey = 'vault_ai.envelope.v2';
const String kSettingsKey = 'vault_ai.settings.v1';
const String kLegacyEnvelopeKey = 'vault_ai.dat.v1';
const String kLegacySecureKeyName = 'vault_data_key_v1';
