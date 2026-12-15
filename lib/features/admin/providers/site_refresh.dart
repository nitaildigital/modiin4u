import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/supabase/supabase_config.dart';

/// The website, for a local check against another copy of it.
const _site = String.fromEnvironment('SITE_URL', defaultValue: 'https://www.modiin4u.co.il');

/// Asks the website to draw these businesses again now: each one's page,
/// every category page it is on, the directory and the restaurants page
/// (site/src/app/api/refresh/route.ts). Without it a save showed only as the
/// site's own copies ran out, two to three minutes later (the client,
/// 15 Dec). [categories] adds categories to those the businesses are in now
/// — one a business was just taken out of, or whose order changed.
///
/// The save has already happened, so callers do not wait for this, and a
/// site that does not answer is only noted: the change still arrives as
/// before.
Future<void> refreshSite({Iterable<String> businesses = const [], Iterable<String> categories = const []}) async {
  final token = SupabaseConfig.client.auth.currentSession?.accessToken;
  if (token == null) return;
  try {
    final res = await http
        .post(
          Uri.parse('$_site/api/refresh/'),
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
          body: jsonEncode({'businesses': businesses.toList(), 'categories': categories.toList()}),
        )
        .timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) debugPrint('Site refresh: ${res.statusCode}');
  } catch (e) {
    debugPrint('Site refresh: $e');
  }
}
