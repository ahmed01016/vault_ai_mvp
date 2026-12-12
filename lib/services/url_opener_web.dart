import 'dart:html' as html;

Future<bool> openExternal(String url) async {
  html.window.open(url, '_blank');
  return true;
}
