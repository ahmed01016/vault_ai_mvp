import 'dart:html' as html;

import 'kv_store.dart';

KeyValueStore createKeyValueStore() => WebKeyValueStore();

class WebKeyValueStore implements KeyValueStore {
  @override
  Future<String?> read(String key) async => html.window.localStorage[key];

  @override
  Future<void> write(String key, String value) async {
    html.window.localStorage[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    html.window.localStorage.remove(key);
  }
}
