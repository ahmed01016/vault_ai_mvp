import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'backup_service.dart';

BackupSink createBackupSink() => IoBackupSink();

/// Mobile/desktop: writes the encrypted envelope to the documents directory and
/// returns the full path so the user can share it from the OS.
class IoBackupSink implements BackupSink {
  @override
  Future<String> save(String fileName, String contents) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsString(contents, flush: true);
    return file.path;
  }
}
