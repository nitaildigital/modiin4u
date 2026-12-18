import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/providers/content_language.dart';
import '../../../core/supabase/supabase_config.dart';
import '../../auth/providers/auth_provider.dart';
import '../../businesses/services/photo_submission.dart';
import '../models/post.dart';

// Recommendations (00098). The migration may not be on the database the app
// talks to yet, so every read here answers "nothing" instead of failing.

const _postColumns =
    'id, author_id, author_name, author_avatar_url, business_id, event_id, '
    'new_place_name, neighborhood_id, title, body, photos, status, me_too_count, approved_at, '
    'businesses!posts_business_id_fkey(name), events!posts_event_id_fkey(title), '
    'neighborhoods!posts_neighborhood_id_fkey(name, name_en)';

List<Post> _posts(List<Map<String, dynamic>> rows) => rows.map(Post.fromJson).toList();

/// The feed: published posts, newest approval first, and above them the
/// reader's own that still wait.
final feedPostsProvider = FutureProvider.autoDispose<List<Post>>((ref) async {
  final me = ref.watch(authProvider.select((u) => u?.id));
  try {
    final client = SupabaseConfig.client;
    final approved = await client
        .from('posts')
        .select(_postColumns)
        .eq('status', 'approved')
        .order('approved_at', ascending: false)
        .limit(100);
    final mine = me == null
        ? const <Map<String, dynamic>>[]
        : await client
              .from('posts')
              .select(_postColumns)
              .eq('author_id', me)
              .eq('status', 'pending')
              .order('created_at', ascending: false);
    return [..._posts(mine), ..._posts(approved)];
  } catch (_) {
    return const [];
  }
});

/// The post a notification or a shared link names; null when it is gone or
/// not this reader's to see.
final postByIdProvider = FutureProvider.autoDispose.family<Post?, String>((ref, id) async {
  ref.watch(authProvider.select((u) => u?.id));
  try {
    final row = await SupabaseConfig.client.from('posts').select(_postColumns).eq('id', id).maybeSingle();
    return row == null || row['status'] == 'rejected' ? null : Post.fromJson(row);
  } catch (_) {
    return null;
  }
});

/// A business's published recommendations. Null when they cannot be read, and
/// the page then leaves the section out.
final businessPostsProvider = FutureProvider.autoDispose.family<List<Post>?, String>((ref, businessId) async {
  try {
    final rows = await SupabaseConfig.client
        .from('posts')
        .select(_postColumns)
        .eq('business_id', businessId)
        .eq('status', 'approved')
        .order('approved_at', ascending: false)
        .limit(100);
    return _posts(rows);
  } catch (_) {
    return null;
  }
});

/// Home's "Recommended this week": approved in the last seven days, the most
/// "Me too" first. Empty, and the strip is left out, when there are none.
final weeklyPostsProvider = FutureProvider.autoDispose<List<Post>>((ref) async {
  try {
    final since = DateTime.now().toUtc().subtract(const Duration(days: 7)).toIso8601String();
    final rows = await SupabaseConfig.client
        .from('posts')
        .select(_postColumns)
        .eq('status', 'approved')
        .gte('approved_at', since)
        .order('me_too_count', ascending: false)
        .order('approved_at', ascending: false)
        .limit(10);
    return _posts(rows);
  } catch (_) {
    return const [];
  }
});

/// What the reader saved, the last saved first. A post since taken down is
/// left out.
final savedPostsProvider = FutureProvider.autoDispose<List<Post>>((ref) async {
  final me = ref.watch(authProvider.select((u) => u?.id));
  if (me == null) return const [];
  try {
    final client = SupabaseConfig.client;
    final saves = await client
        .from('post_saves')
        .select('post_id')
        .eq('profile_id', me)
        .order('created_at', ascending: false)
        .limit(100);
    final ids = [for (final r in saves) r['post_id'] as String];
    if (ids.isEmpty) return const [];
    final rows = await client.from('posts').select(_postColumns).inFilter('id', ids).eq('status', 'approved');
    return _posts(rows)..sort((a, b) => ids.indexOf(a.id).compareTo(ids.indexOf(b.id)));
  } catch (_) {
    return const [];
  }
});

/// The reader's "Me too" and saved posts.
class PostMarks {
  final Set<String> meToo;
  final Set<String> saved;

  /// The count to show for a post toggled since its list was read.
  final Map<String, int> counts;

  const PostMarks({this.meToo = const {}, this.saved = const {}, this.counts = const {}});

  PostMarks copyWith({Set<String>? meToo, Set<String>? saved, Map<String, int>? counts}) =>
      PostMarks(meToo: meToo ?? this.meToo, saved: saved ?? this.saved, counts: counts ?? this.counts);
}

class PostMarksNotifier extends StateNotifier<PostMarks> {
  final String? _me;

  PostMarksNotifier(this._me) : super(const PostMarks()) {
    if (_me != null) _load();
  }

  Future<void> _load() async {
    Future<Set<String>> read(String table) async {
      try {
        final rows = await SupabaseConfig.client.from(table).select('post_id').eq('profile_id', _me!);
        return {for (final r in rows) r['post_id'] as String};
      } catch (_) {
        return const {};
      }
    }

    final (meToo, saved) = await (read('post_me_too'), read('post_saves')).wait;
    if (mounted) state = state.copyWith(meToo: meToo, saved: saved);
  }

  Future<void> toggleMeToo(Post post) async {
    final on = !state.meToo.contains(post.id);
    final before = state;
    final count = (state.counts[post.id] ?? post.meTooCount) + (on ? 1 : -1);
    state = state.copyWith(
      meToo: _with(state.meToo, post.id, on),
      counts: {...state.counts, post.id: count < 0 ? 0 : count},
    );
    await _write('post_me_too', post.id, on, before);
  }

  Future<void> toggleSaved(Post post) async {
    final on = !state.saved.contains(post.id);
    final before = state;
    state = state.copyWith(saved: _with(state.saved, post.id, on));
    await _write('post_saves', post.id, on, before);
  }

  static Set<String> _with(Set<String> set, String id, bool on) => on ? {...set, id} : ({...set}..remove(id));

  Future<void> _write(String table, String postId, bool on, PostMarks before) async {
    try {
      final from = SupabaseConfig.client.from(table);
      if (on) {
        await from.insert({'post_id': postId, 'profile_id': _me});
      } else {
        await from.delete().eq('post_id', postId).eq('profile_id', _me!);
      }
    } catch (e) {
      // Already there (another phone): what was wanted.
      if (e is PostgrestException && e.code == '23505') return;
      if (mounted) state = before;
      rethrow;
    }
  }
}

final postMarksProvider = StateNotifierProvider.autoDispose<PostMarksNotifier, PostMarks>(
  (ref) => PostMarksNotifier(ref.watch(authProvider.select((u) => u?.id))),
);

/// The storage path of a public `media` address, or null for any other.
String? mediaPath(String url) {
  const marker = '/object/public/media/';
  final at = url.indexOf(marker);
  return at < 0 ? null : Uri.decodeComponent(url.substring(at + marker.length).split('?').first);
}

Future<void> _removeFiles(List<String> urls) async {
  final paths = [for (final u in urls) ?mediaPath(u)];
  if (paths.isEmpty) return;
  try {
    await SupabaseConfig.client.storage.from('media').remove(paths);
  } catch (_) {
    // A leftover file is the lesser harm.
  }
}

/// Deletes the reader's own post, then its photographs.
Future<void> deletePost(Post post) async {
  await SupabaseConfig.client.from('posts').delete().eq('id', post.id);
  await _removeFiles(post.photos);
}

/// `%` and `_` as typed, not as wildcards.
String _like(String q) => '%${q.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_')}%';

const _placeColumns = 'id, name, kind, neighborhood_id, neighborhoods!businesses_neighborhood_id_fkey(name, name_en)';

PlaceHit _businessHit(Map<String, dynamic> r) {
  final hood = r['neighborhoods'];
  return PlaceHit(
    kind: r['kind'] == 'park' ? 'park' : 'business',
    id: r['id'] as String,
    name: r['name'] as String? ?? '',
    neighborhoodId: r['neighborhood_id'] as String?,
    neighborhood: hood is Map ? localName(hood['name'] as String? ?? '', hood['name_en'] as String?) : null,
  );
}

/// The one search over businesses, parks and events (published, from the last
/// month on). Names that start with what was typed come first.
Future<List<PlaceHit>> searchPlaces(String query) async {
  final q = query.trim();
  if (q.length < 2) return const [];
  final client = SupabaseConfig.client;
  Future<List<PlaceHit>> businesses() async {
    try {
      final rows = await client
          .from('businesses')
          .select(_placeColumns)
          .eq('status', 'active')
          .ilike('name', _like(q))
          .order('name')
          .limit(20);
      return rows.map(_businessHit).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<PlaceHit>> events() async {
    try {
      final since = DateTime.now().subtract(const Duration(days: 30)).toIso8601String().split('T').first;
      final rows = await client
          .from('events')
          .select('id, title')
          .eq('status', 'published')
          .gte('start_date', since)
          .ilike('title', _like(q))
          .order('start_date')
          .limit(10);
      return [for (final r in rows) PlaceHit(kind: 'event', id: r['id'] as String, name: r['title'] as String? ?? '')];
    } catch (_) {
      return const [];
    }
  }

  final (a, b) = await (businesses(), events()).wait;
  final lower = q.toLowerCase();
  int rank(PlaceHit h) => h.name.toLowerCase().startsWith(lower) ? 0 : 1;
  final all = [...a, ...b];
  all.sort((x, y) => rank(x).compareTo(rank(y)));
  return all;
}

/// The business a form opened from its page starts with.
Future<PlaceHit?> placeForBusiness(String id) async {
  try {
    final row = await SupabaseConfig.client
        .from('businesses')
        .select(_placeColumns)
        .eq('id', id)
        .eq('status', 'active')
        .maybeSingle();
    return row == null ? null : _businessHit(row);
  } catch (_) {
    return null;
  }
}

/// Whether this account has still to accept the terms before posting. Asked
/// when unsure: the database refuses a post without it.
final needsUgcTermsProvider = FutureProvider.autoDispose<bool>((ref) async {
  final me = ref.watch(authProvider.select((u) => u?.id));
  if (me == null) return true;
  try {
    final row = await SupabaseConfig.client.from('profiles').select('ugc_terms_accepted_at').eq('id', me).maybeSingle();
    return row?['ugc_terms_accepted_at'] == null;
  } catch (_) {
    return true;
  }
});

/// Sends a recommendation and returns the status the database gave it:
/// 'approved' (published) or 'pending' (waits for the panel).
Future<String> submitPost({
  required List<({Uint8List bytes, String name})> photos,
  required bool acceptTerms,
  required String body,
  String? title,
  PlaceHit? place,
  String? newPlaceName,
  String? newPlaceKind,
  String? newPlaceNeighborhoodId,
}) async {
  final client = SupabaseConfig.client;
  final uid = client.auth.currentUser?.id;
  if (uid == null) throw StateError('signed-out');
  if (acceptTerms) {
    await client.from('profiles').update({'ugc_terms_accepted_at': DateTime.now().toUtc().toIso8601String()}).eq('id', uid);
  }
  final urls = <String>[];
  try {
    for (final p in photos) {
      urls.add(await PhotoSubmissions.uploadForPost(bytes: p.bytes, fileName: p.name));
    }
    final row = await client
        .from('posts')
        .insert({
          'author_id': uid,
          'business_id': ?(place != null && place.kind != 'event' ? place.id : null),
          'event_id': ?(place?.kind == 'event' ? place!.id : null),
          'new_place_name': ?newPlaceName,
          'new_place_kind': ?newPlaceKind,
          'neighborhood_id': ?(newPlaceName != null ? newPlaceNeighborhoodId : place?.neighborhoodId),
          'title': ?(title == null || title.isEmpty ? null : title),
          'body': body,
          'photos': urls,
          'no_connection': true,
        })
        .select('status')
        .single();
    return row['status'] as String? ?? 'pending';
  } catch (_) {
    await _removeFiles(urls);
    rethrow;
  }
}

/// What the database refused a post for, in the reader's language.
String postErrorMessage(Object error, {required bool he}) {
  String t(String en, String hebrew) => he ? hebrew : en;
  final text = error is PostgrestException ? '${error.code} ${error.message}' : '$error';
  if (text.contains('terms-not-accepted')) {
    return t('Please accept the terms of use before posting.', 'יש לאשר את תנאי השימוש לפני פרסום.');
  }
  if (text.contains('daily-limit')) {
    return t('You can post up to 3 recommendations a day. Try again tomorrow.', 'אפשר לפרסם עד 3 המלצות ביום. נסו שוב מחר.');
  }
  if (text.contains('place-limit')) {
    return t('You already recommended this place in the last 90 days.', 'כבר המלצתם על המקום הזה ב־90 הימים האחרונים.');
  }
  if (text.contains('place-required')) {
    return t('Choose the place you are recommending.', 'יש לבחור את המקום שעליו ממליצים.');
  }
  if (text.contains('photo-required')) {
    return t('Add at least one photo.', 'יש להוסיף לפחות תמונה אחת.');
  }
  if (text.contains('name-not-allowed')) return nameNotAllowedMessage(he: he);
  if (text.contains('PGRST205') || text.contains('42P01')) {
    return t('Recommendations are not available yet.', 'ההמלצות עדיין לא זמינות.');
  }
  return t('Could not send. Please try again.', 'לא ניתן היה לשלוח. נסו שוב.');
}

String nameNotAllowedMessage({required bool he}) => he
    ? 'השם מכיל מילה שאינה מותרת. בחרו שם אחר.'
    : 'That name contains a word that is not allowed. Please choose another.';
