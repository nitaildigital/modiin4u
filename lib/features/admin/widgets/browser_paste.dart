// The browser's own paste, for the article editor.
//
// In a browser, Ctrl+V / Cmd+V is not seen by the editor as a paste: the
// browser puts the clipboard's plain text into Flutter's hidden text field,
// and the editor takes it as typed. Formatting from Google Docs or Word, and
// WhatsApp's *bold*, never reached the editor's paste handling (27 Nov). The
// browser's paste event carries the clipboard's HTML and plain text without
// asking for permission, so the editor listens to it on the web.
export 'browser_paste_stub.dart'
    if (dart.library.js_interop) 'browser_paste_web.dart';
