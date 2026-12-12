import 'url_opener_io.dart'
    if (dart.library.js_interop) 'url_opener_web.dart'
    if (dart.library.html) 'url_opener_web.dart' as impl;

/// Opens an external link in the platform browser. Returns false when the
/// platform has no way to open one.
Future<bool> openExternal(String url) => impl.openExternal(url);
