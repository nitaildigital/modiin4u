import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_config.dart';
import 'admin_table_notifier.dart' show recordAdminAction, updateRow;

/// Who writes the stories (`authors`, migration 00091): a name, a page on
/// the site (`/author/<slug>/`), a photo, a short bio, a role and their links.
/// One row is the default — the newsroom, "מערכת מודיעין בשבילך" — and an
/// article that names no author is the newsroom's. The panel hides an author
/// rather than deleting one; a hidden author's articles show the newsroom.
final adminAuthorsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final rows = await SupabaseConfig.client
      .from('authors')
      .select('id, name, slug, bio, avatar_url, role, facebook, linkedin, email, is_default, is_active, sort_order')
      .order('is_default', ascending: false)
      .order('sort_order')
      .order('name');
  return List<Map<String, dynamic>>.from(rows);
});

/// The address part of an author's page: lower-case Latin letters and
/// digits, words joined by hyphens — the database's own check.
final authorSlugPattern = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');

/// Adds an author, or changes one, and records it in the activity log.
Future<void> saveAuthor(String? id, Map<String, dynamic> fields, {Map<String, dynamic>? before}) async {
  if (id == null) {
    final row = await SupabaseConfig.client.from('authors').insert(fields).select('id').single();
    await recordAdminAction(
      action: 'create',
      table: 'authors',
      rowId: row['id'] as String,
      fields: fields,
      label: fields['name'] as String?,
    );
  } else {
    await updateRow('authors', id, fields);
    await recordAdminAction(
      action: 'update',
      table: 'authors',
      rowId: id,
      fields: fields,
      before: before,
      label: (fields['name'] ?? before?['name']) as String?,
    );
  }
}
