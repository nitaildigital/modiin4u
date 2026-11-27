/// Away from the web there is no browser paste to listen to: the editor's own
/// paste handling sees every paste.
void Function() listenToBrowserPaste(bool Function(String? html, String? text) onPaste) => () {};
