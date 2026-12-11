import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/supabase/supabase_config.dart';

/// Google Discover shows a story large only with a picture at least this
/// wide (the client's Discover & AI tasks, 10 Dec).
const discoverMinWidth = 1200;

/// The width and height of the picture at [url], read by loading it as the
/// panel shows it — the original from storage, never a resized copy. Null
/// when it cannot be loaded (another site that does not allow it, a broken
/// address) or takes too long: no size is better than a wrong one.
Future<Size?> measureImage(String url) {
  final completer = Completer<Size?>();
  final stream = NetworkImage(url).resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      if (!completer.isCompleted) {
        completer.complete(Size(info.image.width.toDouble(), info.image.height.toDouble()));
      }
      stream.removeListener(listener);
    },
    onError: (_, _) {
      if (!completer.isCompleted) completer.complete(null);
      stream.removeListener(listener);
    },
  );
  stream.addListener(listener);
  return completer.future.timeout(const Duration(seconds: 20), onTimeout: () {
    stream.removeListener(listener);
    return null;
  });
}

/// Keeps the picture's size (`image_sizes`, 00091), which the site prints in
/// the article's share tags and its feed. Best effort: a size not recorded
/// leaves those tags without one, as before, so a failure here is not the
/// save's.
Future<void> recordImageSize(String url, Size size) async {
  try {
    await SupabaseConfig.client.from('image_sizes').upsert({
      'url': url,
      'width': size.width.round(),
      'height': size.height.round(),
      'measured_at': DateTime.now().toUtc().toIso8601String(),
    });
  } catch (e) {
    debugPrint('image_sizes: could not record $url: $e');
  }
}
