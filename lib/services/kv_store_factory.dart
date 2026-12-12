import 'kv_store.dart';
import 'kv_store_io.dart'
    if (dart.library.js_interop) 'kv_store_web.dart'
    if (dart.library.html) 'kv_store_web.dart' as impl;

KeyValueStore createKeyValueStore() => impl.createKeyValueStore();
