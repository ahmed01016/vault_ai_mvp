import 'dart:html' as html;

import 'backup_service.dart';

BackupSink createBackupSink() => WebBackupSink();

/// Web: hands the encrypted envelope to the browser as a file download.
class WebBackupSink implements BackupSink {
  @override
  Future<String> save(String fileName, String contents) async {
    final bytes = html.Blob(<Object>[contents], 'application/json');
    final url = html.Url.createObjectUrlFromBlob(bytes);
    final anchor = html.AnchorElement(href: url)
      ..download = fileName
      ..style.display = 'none';
    html.document.body?.children.add(anchor);
    anchor.click();
    anchor.remove();
    html.Url.revokeObjectUrl(url);
    return fileName;
  }
}
