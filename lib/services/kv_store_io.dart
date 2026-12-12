import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'kv_store.dart';

KeyValueStore createKeyValueStore() => IoKeyValueStore();

/// Mobile/desktop backend: one small file per key, written through a temp file
/// so a crash mid-write cannot truncate the vault.
class IoKeyValueStore implements KeyValueStore {
  Future<Directory> get _dir async {
    final directory = await getApplicationSupportDirectory();
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<File> _file(String key) async => File('${(await _dir).path}/$key');

  @override
  Future<String?> read(String key) async {
    final file = await _file(key);
    if (!await file.exists()) return null;
    return file.readAsString();
  }

  @override
  Future<void> write(String key, String value) async {
    final file = await _file(key);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(value, flush: true);
    await temp.rename(file.path);
  }

  @override
  Future<void> delete(String key) async {
    final file = await _file(key);
    if (await file.exists()) await file.delete();
  }
}
