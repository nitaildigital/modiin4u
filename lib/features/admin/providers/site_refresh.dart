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
/// — one a business was just taken out of, or whose order changed. A deal, a
/// job or a review is its business's page; [articles] are stories whose page
/// changed: the text, or a comment on it.
///
/// The save has already happened, so callers do not wait for this, and a
/// site that does not answer is only noted: the change still arrives as
/// before.
Future<void> refreshSite({Iterable<String> businesses = const [], Iterable<String> categories = const [], Iterable<String> articles = const []}) async {
  final token = SupabaseConfig.client.auth.currentSession?.accessToken;
  if (token == null) return;
  try {
    final res = await http
        .post(
          Uri.parse('$_site/api/refresh/'),
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
          body: jsonEncode({'businesses': businesses.toList(), 'categories': categories.toList(), 'articles': articles.toList()}),
        )
        .timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) debugPrint('Site refresh: ${res.statusCode}');
  } catch (e) {
    debugPrint('Site refresh: $e');
  }
}

/// [refreshSite] for a row known only by its table and id: reads whose page
/// it is on. Reports and the trash change rows of every kind, and a comment
/// says only what it was left on.
Future<void> refreshSiteFor(String table, String id) async {
  final client = SupabaseConfig.client;
  Future<void> businessOf(String from, String row) async {
    final r = await client.from(from).select('business_id').eq('id', row).maybeSingle();
    final business = r?['business_id'];
    if (business is String) await refreshSite(businesses: [business]);
  }

  try {
    switch (table) {
      case 'businesses':
        await refreshSite(businesses: [id]);
      case 'articles':
        await refreshSite(articles: [id]);
      case 'offers' || 'reviews' || 'jobs' || 'posts':
        await businessOf(table, id);
      case 'comments':
        final c = await client.from('comments').select('entity_type, entity_id').eq('id', id).maybeSingle();
        final on = c?['entity_id'];
        if (on is! String) return;
        switch (c!['entity_type']) {
          case 'article' || 'article_web':
            await refreshSite(articles: [on]);
          case 'review':
            await businessOf('reviews', on);
        }
    }
  } catch (e) {
    // The change itself is made; the site catches up by itself.
    debugPrint('Site refresh: $e');
  }
}
