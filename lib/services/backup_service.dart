import 'backup_service_io.dart'
    if (dart.library.js_interop) 'backup_service_web.dart'
    if (dart.library.html) 'backup_service_web.dart' as impl;

/// Where an encrypted backup file goes: a browser download on web, a file in
/// the documents directory elsewhere. Returns the file name or full path.
abstract class BackupSink {
  Future<String> save(String fileName, String contents);
}

BackupSink createBackupSink() => impl.createBackupSink();
