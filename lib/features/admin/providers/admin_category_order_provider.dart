import 'dart:async';

import '../../../core/supabase/supabase_config.dart';
import '../../businesses/models/business.dart' show promotedNow;
import 'admin_table_notifier.dart';
import 'site_refresh.dart';

/// A category's businesses as the order dialog shows them: those with a
/// place set by hand, in it, and the rest in the order the site gives them.
typedef CategoryOrder = ({List<Map<String, dynamic>> placed, List<Map<String, dynamic>> rest});

/// Reads the businesses [categoryId]'s page lists — its own and its active
/// sub-categories' — in the page's order (businessesInCategory on the site).
/// A placed business that is not live now is listed too, so that saving the
/// order does not quietly take its place away.
Future<CategoryOrder> fetchCategoryOrder(String categoryId) async {
  final client = SupabaseConfig.client;
  final children = List<Map<String, dynamic>>.from(
    await client.from('categories').select('id').eq('parent_id', categoryId).eq('is_active', true),
  );

  // A thousand at a time: PostgREST stops there and says nothing.
  const page = 1000;
  final links = <Map<String, dynamic>>[];
  for (var from = 0; ; from += page) {
    final rows = List<Map<String, dynamic>>.from(
      await client
          .from('entity_categories')
          .select('entity_id, category_id, sort_order')
          .eq('entity_type', 'business')
          .inFilter('category_id', [categoryId, for (final c in children) c['id'] as String])
          .order('entity_id')
          .order('category_id')
          .range(from, from + page - 1),
    );
    links.addAll(rows);
    if (rows.length < page) break;
  }
  final ids = {for (final l in links) l['entity_id'] as String};
  final place = {
    for (final l in links)
      if (l['category_id'] == categoryId && l['sort_order'] != null)
        l['entity_id'] as String: (l['sort_order'] as num).toInt(),
  };

  final all = <Map<String, dynamic>>[];
  for (var from = 0; ; from += page) {
    final rows = List<Map<String, dynamic>>.from(
      await client
          .from('businesses')
          .select('id, name, status, kind, cover_url, og_image_url, promoted_until, is_featured, featured_start, featured_end')
          .order('promoted_until', ascending: false, nullsFirst: false)
          .order('created_at', ascending: false)
          .order('id', ascending: true)
          .range(from, from + page - 1),
    );
    all.addAll(rows);
    if (rows.length < page) break;
  }

  bool live(Map<String, dynamic> b) => b['status'] == 'active' && b['kind'] == 'business';
  bool photo(Map<String, dynamic> b) =>
      ((b['cover_url'] ?? b['og_image_url']) as String? ?? '').isNotEmpty;
  final mine = all.where((b) => ids.contains(b['id'])).toList();
  final rest = mine.where((b) => live(b) && !place.containsKey(b['id'])).toList();
  return (
    placed: mine.where((b) => place.containsKey(b['id'])).toList()
      ..sort((a, b) => place[a['id']]!.compareTo(place[b['id']]!)),
    rest: [
      ...rest.where(promotedNow),
      ...rest.where((b) => !promotedNow(b) && photo(b)),
      ...rest.where((b) => !promotedNow(b) && !photo(b)),
    ],
  );
}

/// Saves the businesses that open the category's page, first to last; no
/// other business keeps a place there (`set_category_order`, 00096).
Future<void> saveCategoryOrder(String categoryId, List<String> businessIds, {String? categoryName}) async {
  await SupabaseConfig.client.rpc(
    'set_category_order',
    params: {'p_category': categoryId, 'p_businesses': businessIds},
  );
  await recordAdminAction(
    action: 'update',
    table: 'categories',
    rowId: categoryId,
    fields: {'business_order': businessIds},
    label: categoryName,
  );
  unawaited(refreshSite(categories: [categoryId]));
}
