import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Calls [onPaste] with the clipboard's HTML and plain text (null when the
/// clipboard has none) on each paste in the page. When it returns true it has
/// pasted, and the browser's own paste is stopped. Returns what removes the
/// listener.
///
/// It listens on the window before anything else does (capture), so the
/// browser has not yet put the text into Flutter's field.
void Function() listenToBrowserPaste(bool Function(String? html, String? text) onPaste) {
  final listener = ((web.ClipboardEvent e) {
    final data = e.clipboardData;
    if (data == null) return;
    final html = data.getData('text/html');
    final text = data.getData('text/plain');
    if (onPaste(html.isEmpty ? null : html, text.isEmpty ? null : text)) {
      e.preventDefault();
      e.stopImmediatePropagation();
    }
  }).toJS;
  web.window.addEventListener('paste', listener, true.toJS);
  return () => web.window.removeEventListener('paste', listener, true.toJS);
}
