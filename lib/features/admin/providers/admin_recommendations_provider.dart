import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_config.dart';
import 'admin_table_notifier.dart';
import 'site_refresh.dart';

/// Residents' recommendations (00098), for moderation. Opens on the queue.
///
/// The embeds name their foreign keys: "me too" and saved posts also join
/// `posts` to `profiles`, which would make a bare embed ambiguous.
final adminRecommendationsProvider =
    StateNotifierProvider.autoDispose<
      AdminRecommendationsNotifier,
      AsyncValue<List<Map<String, dynamic>>>
    >((ref) {
      return AdminRecommendationsNotifier();
    });

class AdminRecommendationsNotifier extends AdminTableNotifier {
  AdminRecommendationsNotifier()
    : super(
        table: 'posts',
        searchColumns: const ['title', 'body', 'author_name', 'new_place_name'],
        columns:
            '*, businesses!posts_business_id_fkey(name, kind), '
            'events!posts_event_id_fkey(title), '
            'neighborhoods!posts_neighborhood_id_fkey(name), '
            'profiles!posts_author_id_fkey(posts_need_approval, is_banned)',
        orderBy: 'created_at',
      ) {
    setStatusFilter('pending');
  }

  /// Through the database function: it also adds a new place to the
  /// directory and closes the reports on the post.
  Future<void> approve(String id) async {
    await SupabaseConfig.client.rpc('approve_post', params: {'p_id': id});
    await recordAdminAction(action: 'approve', table: table, rowId: id, fields: {'status': 'approved'});
    // Read after the approval: a new place has only now got its business.
    unawaited(_refresh(id));
    await load();
  }

  /// [reason] is sent to the author as written (the notification in 00098).
  Future<void> reject(String id, String reason) async {
    await update(id, {'status': 'rejected', 'reject_reason': reason});
    unawaited(_refresh(id));
  }

  /// Off the app and the site, and approving puts it back.
  Future<void> hide(String id) async {
    await updateStatus(id, 'hidden');
    unawaited(_refresh(id));
  }

  /// A restricted author's every post waits for approval.
  Future<void> setRestricted(String authorId, bool restricted) async {
    final fields = {'posts_need_approval': restricted};
    await updateRow('profiles', authorId, fields);
    await recordAdminAction(action: 'update', table: 'profiles', rowId: authorId, fields: fields);
    await load();
  }

  Future<void> _refresh(String id) => refreshSiteFor('posts', id);
}

/// How many posts each of these authors has, by status — what a moderator
/// looks at before trusting one. Keyed by the ids sorted and joined.
final adminPostHistoryProvider =
    FutureProvider.autoDispose.family<Map<String, Map<String, int>>, String>((ref, joined) async {
      // A reload of the list means something was decided: count again.
      ref.watch(adminRecommendationsProvider);
      final rows = await SupabaseConfig.client
          .from('posts')
          .select('author_id, status')
          .inFilter('author_id', joined.split(','));
      final out = <String, Map<String, int>>{};
      for (final r in rows) {
        final byStatus = out.putIfAbsent(r['author_id'] as String, () => {});
        final status = r['status'] as String;
        byStatus[status] = (byStatus[status] ?? 0) + 1;
      }
      return out;
    });

/// The words that hold a post, comment or review for approval (00098).
final adminBannedWordsProvider =
    StateNotifierProvider.autoDispose<
      AdminTableNotifier,
      AsyncValue<List<Map<String, dynamic>>>
    >((ref) {
      return AdminTableNotifier(
        table: 'banned_words',
        searchColumns: const ['word'],
        orderBy: 'word',
        ascending: true,
        hasStatus: false,
        limit: 1000,
      );
    });
