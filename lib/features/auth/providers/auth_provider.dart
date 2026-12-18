import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../businesses/services/pending_business_media.dart';
import '../models/user_model.dart';

/// The signed-in person, or null.
///
/// Backed by Supabase rather than by anything held in the app: the session is
/// restored from disk on launch, so whoever was signed in stays signed in, and
/// it goes away on every device when the account is deleted.
final authProvider = StateNotifierProvider<AuthNotifier, UserModel?>((ref) {
  return AuthNotifier(ref);
});

final isLoggedInProvider = Provider<bool>((ref) {
  return ref.watch(authProvider) != null;
});

/// Set when someone arrives from a password-reset link.
///
/// The link signs them in, so without this the app would simply open as
/// though they had signed in normally and never ask for the new password.
final passwordResetPendingProvider = StateProvider<bool>((ref) => false);

/// True until the stored session has been read back.
///
/// A signed-in person is null for the first moments after launch, so a screen
/// that sends signed-out visitors to the sign-in page has to wait for this
/// rather than acting on that first null.
final authRestoringProvider = StateProvider<bool>((ref) => true);

/// How long Supabase says to wait, from the refusal it sends back.
///
/// A resend that comes too soon is answered in English — "For security
/// purposes, you can only request this after 47 seconds." That is not a
/// sentence to hand a Hebrew reader, but the number in it is the useful part,
/// so it is pulled out and the sentence rebuilt in their language. Null when
/// the failure is not a rate limit, and the message is then shown as it came.
String? resendWaitSeconds(Object error) {
  if (error is! AuthException) return null;
  final rateLimited = error.statusCode == '429' || error.code == 'over_email_send_rate_limit';
  if (!rateLimited) return null;
  return RegExp(r'(\d+)\s*second').firstMatch(error.message)?.group(1) ?? '';
}

/// Thrown by [AuthNotifier.signUp] when the address already has an account.
///
/// With email confirmation on, Supabase does not refuse such a sign-up: it
/// answers as though it worked, sends nothing, and hides the account behind
/// an empty list of identities, so that a stranger cannot test which
/// addresses are registered. The screen would then say "check your email" for
/// an email that never comes — the person needs to sign in or reset their
/// password instead.
class EmailAlreadyRegistered implements Exception {
  const EmailAlreadyRegistered();
}

class AuthNotifier extends StateNotifier<UserModel?> {
  final SupabaseClient _client = SupabaseConfig.client;
  final Ref _ref;
  StreamSubscription<AuthState>? _sub;

  /// Where Supabase sends someone back to after they follow a link in an
  /// email — confirming their address, or resetting a password.
  ///
  /// The web address, not the app's own scheme. A link in an email is opened
  /// by whatever reads the email, which is often a desktop browser where no
  /// app scheme exists at all; a web page works everywhere and needs no
  /// per-platform setup. The same build serves `/auth/callback`, so the page
  /// the link lands on is the app's own.
  ///
  /// The custom scheme stays registered on both platforms, so a link opened
  /// on the phone can be switched to it later without another release.
  ///
  /// Whatever this is set to must also be listed under Redirect URLs in the
  /// Supabase dashboard, or the link is refused.
  static const redirectUrl = String.fromEnvironment(
    'AUTH_REDIRECT_URL',
    defaultValue: 'https://app.modiin4u.co.il/auth/callback',
  );

  AuthNotifier(this._ref) : super(null) {
    _sub = _client.auth.onAuthStateChange.listen((event) async {
      // Arriving from a reset link signs the person in. The app has to stop
      // and ask for the new password rather than carrying on as normal.
      if (event.event == AuthChangeEvent.passwordRecovery) {
        Future.microtask(() => _ref.read(passwordResetPendingProvider.notifier).state = true);
      }

      final user = event.session?.user;
      if (user == null) {
        if (mounted) state = null;
      } else if (event.event == AuthChangeEvent.tokenRefreshed &&
          (state?.id == user.id || _loadingId == user.id)) {
        // The hourly renewal of the same person's token, also sent on a
        // return after more than an hour. It read the profile again with
        // three queries and set a new user, which every screen watching the
        // account took as a change and reloaded its own data (6 Nov). The
        // profile has not changed, so nothing is read. Also while that
        // person's profile is still being read: a launch with an expired
        // token sends the stored session and then its renewal straight
        // after, and the profile was read twice (24 Nov).
      } else {
        await _loadProfile(user);
      }
      _doneRestoring();
    });

    // Nothing stored means nothing to wait for, and the stream stays quiet
    // until someone signs in.
    if (_client.auth.currentSession == null) _doneRestoring();

    // Back from the background: the account may have been deleted meanwhile
    // (from the panel, or by a deletion request). The check at start missed
    // that while the app stayed open, and every write then failed with
    // "Could not save" — the profile it wrote for was gone.
    // After two minutes away, as the app's other data: every quick look at
    // another app asked the server (24 Nov). A write refused for a deleted
    // account still asks at once (signOutIfAccountGone from the screen).
    _lifecycle = AppLifecycleListener(
      onHide: () => _hiddenAt = DateTime.now(),
      onResume: () {
        final hidden = _hiddenAt;
        _hiddenAt = null;
        if (hidden == null || DateTime.now().difference(hidden) >= const Duration(minutes: 2)) {
          signOutIfAccountGone();
        }
      },
    );
  }

  AppLifecycleListener? _lifecycle;

  DateTime? _hiddenAt;

  /// The person whose profile is being read now, if any.
  String? _loadingId;

  /// Signs out when the server no longer knows this session's account, and
  /// says whether it did. Called on resume, and by a screen whose write was
  /// refused for a profile that no longer exists.
  Future<bool> signOutIfAccountGone() async {
    if (_client.auth.currentSession == null) return false;
    if (!await _accountGone()) return false;
    await _client.auth.signOut();
    if (mounted) state = null;
    return true;
  }

  /// Deferred, because Riverpod forbids writing another provider while this
  /// one is still being created — and the stored session resolves fast enough
  /// that this can land during the constructor.
  void _doneRestoring() {
    Future.microtask(() {
      if (!mounted) return;
      if (_ref.read(authRestoringProvider)) {
        _ref.read(authRestoringProvider.notifier).state = false;
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _lifecycle?.dispose();
    super.dispose();
  }

  // ── Signing in ──
  //
  // Email and password, as the design has it: the sign-in screen shows a
  // password field with "Remember Me" and "Forgot Password?", and sign-up
  // asks for a password and a confirmation.

  Future<void> signIn({required String email, required String password}) async {
    // With no connection the request can hang for a minute or more with the
    // button spinning; after 20 seconds the screen says it is the network
    // (its message check reads "network").
    await _client.auth
        .signInWithPassword(email: email.trim(), password: password)
        .timeout(const Duration(seconds: 20), onTimeout: () => throw Exception('network timeout'));
  }

  /// Creates the account.
  ///
  /// [data] is written to the account's metadata, where the trigger in
  /// migration 00015 reads `full_name` when it creates the profile row.
  ///
  /// Returns true when a session came back. It does not when the project
  /// requires the address to be confirmed first, and the screen then says to
  /// check the email rather than pretending to be signed in.
  ///
  /// Throws [EmailAlreadyRegistered] when the address already has an account.
  Future<bool> signUp({required String email, required String password, Map<String, dynamic>? data}) async {
    final AuthResponse res;
    try {
      res = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: data,
        emailRedirectTo: redirectUrl,
      );
    } on AuthException catch (e) {
      // Without email confirmation Supabase does say so outright.
      if (e.code == 'user_already_exists') throw const EmailAlreadyRegistered();
      rethrow;
    }
    if (res.session == null && (res.user?.identities?.isEmpty ?? false)) {
      throw const EmailAlreadyRegistered();
    }
    return res.session != null;
  }

  /// Sends the confirmation email again.
  ///
  /// Someone who signs up and loses the email is otherwise stuck: they cannot
  /// sign in, and signing up again with the same address is refused.
  Future<void> resendConfirmation(String email) {
    return _client.auth.resend(type: OtpType.signup, email: email.trim(), emailRedirectTo: redirectUrl);
  }

  /// Sends the "forgot password" email.
  Future<void> sendPasswordReset(String email) {
    return _client.auth.resetPasswordForEmail(email.trim(), redirectTo: redirectUrl);
  }

  /// Sets a new password after following a reset link.
  ///
  /// The link puts a session in place, so no old password is asked for — that
  /// is the whole point of resetting one.
  Future<void> completePasswordReset(String newPassword) async {
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  /// Changes the password of whoever is signed in.
  ///
  /// Supabase has no "check the old one" step, so the screen verifies it by
  /// signing in with it first — otherwise a borrowed unlocked phone could
  /// change the password without knowing it.
  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    final email = _client.auth.currentUser?.email;
    if (email == null) throw AuthException('not signed in');

    await _client.auth.signInWithPassword(email: email, password: currentPassword);
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  Future<void> logout() async {
    await _client.auth.signOut();
    state = null;
  }

  // ── The profile row ──

  Future<void> _loadProfile(User user) async {
    // The read takes a moment; a sign-out in the meantime (the splash ending
    // a session "Remember me" did not keep) must not be undone by its answer
    // arriving afterwards and putting the account back on screen.
    bool current() => mounted && _client.auth.currentUser?.id == user.id;
    _loadingId = user.id;
    try {
      // The neighbourhood by its key, named: a table that links profiles and
      // neighbourhoods (as 00071's ratings did, until 00072) makes a bare
      // `neighborhoods(name)` ambiguous, the read fails, and everyone loads
      // without name or role.
      final row = await _client
          .from('profiles')
          .select('*, neighborhoods!profiles_neighborhood_id_fkey(name)')
          .eq('id', user.id)
          .maybeSingle();

      if (row == null) {
        // No profile can mean the account was deleted — from the panel, or
        // on a deletion request — while this phone kept its session, which
        // stays valid for up to an hour and showed the deleted account as
        // signed in. Asked, the server says so, and the session goes.
        if (await _accountGone()) {
          await _client.auth.signOut();
          return;
        }
        // The trigger in migration 00015 creates this row. If that migration
        // has not run, fall back to what the session already tells us so the
        // app is usable rather than stuck on a spinner.
        if (current()) state = _fromSession(user);
        return;
      }
      // Two separate questions: asked together, not one after the other.
      final (isAdmin, businessId) =
          await (_isAdmin(user.id), _ownedBusinessId(user.id)).wait;
      if (current()) {
        state = _fromRow(row, user, isAdmin: isAdmin, businessId: businessId);
      }
      // The logo and photos a business sign-up picked go up now that there
      // is a session to store them with.
      if (businessId != null) {
        unawaited(PendingBusinessMedia.uploadForCurrentUser(_client));
      }
    } catch (_) {
      if (current()) state = _fromSession(user);
    } finally {
      if (_loadingId == user.id) _loadingId = null;
    }
  }

  /// Whether the server no longer knows this session's account. Only a clear
  /// answer counts: no connection is not a deleted account, and neither is
  /// an expired token.
  ///
  /// This runs on every return from the background, and an access token
  /// lasts an hour. Back after longer, `getUser()` sent the expired token
  /// before the client had renewed it; the server refuses that with 403
  /// `bad_jwt`, which was read as "deleted", and the person was signed out —
  /// the client could not stay signed in (8 Oct). So the session is renewed
  /// first when it has expired, and only "no such user" signs out.
  Future<bool> _accountGone() async {
    try {
      if (_client.auth.currentSession?.isExpired ?? false) {
        await _client.auth.refreshSession();
      }
      await _client.auth.getUser();
      return false;
    } on AuthException catch (e) {
      return e.code == 'user_not_found' || e.statusCode == '404';
    } catch (_) {
      return false;
    }
  }

  /// Asks the database rather than reading `admin_users` directly.
  ///
  /// `is_admin()` is SECURITY DEFINER, so it answers for an administrator
  /// whether or not that table is readable — and once migration 00014 makes
  /// it admin-only, a direct read would come back empty for everyone else
  /// anyway. This is also the same answer the row level security policies
  /// use, so the app and the database cannot disagree about who is an admin.
  Future<bool> _isAdmin(String id) async {
    try {
      return await _client.rpc('is_admin') as bool? ?? false;
    } catch (_) {
      return false;
    }
  }

  /// The business this account owns, if any — pending or live. "Owner" is not
  /// a stored role (00051): a business account is one that owns a business,
  /// which a business sign-up creates (00068) and the panel can assign.
  Future<String?> _ownedBusinessId(String id) async {
    try {
      final row = await _client
          .from('businesses')
          .select('id')
          .eq('owner_id', id)
          .order('created_at')
          .limit(1)
          .maybeSingle();
      return row?['id'] as String?;
    } catch (_) {
      return null;
    }
  }

  UserModel _fromSession(User user) => UserModel(
    id: user.id,
    name: (user.email ?? '').split('@').first,
    email: user.email ?? '',
    phone: user.phone ?? '',
    createdAt: DateTime.tryParse(user.createdAt) ?? DateTime.now(),
  );

  UserModel _fromRow(Map<String, dynamic> row, User user, {required bool isAdmin, String? businessId}) {
    final hood = row['neighborhoods'];
    return UserModel(
      id: user.id,
      name: (row['full_name'] as String?) ?? '',
      email: (row['email'] as String?) ?? user.email ?? '',
      phone: (row['phone'] as String?) ?? '',
      neighborhood: hood is Map ? hood['name'] as String? : null,
      neighborhoodId: row['neighborhood_id'] as String?,
      avatarUrl: row['avatar_url'] as String?,
      points: (row['points'] as num?)?.toInt() ?? 0,
      isVerifiedResident: row['is_verified'] as bool? ?? false,
      isBanned: row['is_banned'] as bool? ?? false,
      isBroker: row['is_broker'] as bool? ?? false,
      brokerUrl: row['broker_url'] as String?,
      healthEnabled: row['health_enabled'] as bool? ?? false,
      familyStatus: row['family_status'] as String?,
      hasPet: row['has_pet'] as bool?,
      dateOfBirth: DateTime.tryParse(row['date_of_birth'] as String? ?? ''),
      role: isAdmin
          ? UserRole.admin
          : businessId != null
          ? UserRole.businessOwner
          : UserRole.user,
      ownedBusinessId: businessId,
      createdAt: DateTime.tryParse(row['created_at'] as String? ?? '') ?? DateTime.now(),
      lastLoginAt: DateTime.tryParse(row['last_login_at'] as String? ?? ''),
    );
  }

  /// Re-reads the row, for after an edit elsewhere.
  Future<void> refresh() async {
    final user = _client.auth.currentUser;
    if (user != null) await _loadProfile(user);
  }

  // ── Editing ──

  Future<void> updateProfile({
    String? name,
    String? phone,
    String? neighborhood,
    String? avatarUrl,
    String? familyStatus,
    bool? hasPet,
    DateTime? dateOfBirth,
    String? brokerUrl,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    final patch = <String, dynamic>{
      'full_name': ?name,
      'phone': ?phone,
      'avatar_url': ?avatarUrl,
      'family_status': ?familyStatus,
      'has_pet': ?hasPet,
      // A date column, so the time half of the timestamp is dropped.
      'date_of_birth': ?dateOfBirth?.toIso8601String().split('T').first,
      // Empty clears the link; the database accepts only a web address.
      if (brokerUrl != null) 'broker_url': brokerUrl.isEmpty ? null : brokerUrl,
    };
    if (patch.isNotEmpty) {
      await _client.from('profiles').update(patch).eq('id', user.id);
    }

    // Held locally as a name, stored as an id, so it is resolved separately.
    if (neighborhood != null) await _setNeighborhood(user.id, neighborhood);

    state = state?.copyWith(
      name: name,
      phone: phone,
      neighborhood: neighborhood,
      avatarUrl: avatarUrl,
      familyStatus: familyStatus,
      hasPet: hasPet,
      dateOfBirth: dateOfBirth,
      brokerUrl: brokerUrl,
    );
  }

  Future<void> _setNeighborhood(String profileId, String name) async {
    try {
      final row = await _client.from('neighborhoods').select('id').eq('name', name).maybeSingle();
      if (row == null) return;
      await _client.from('profiles').update({'neighborhood_id': row['id']}).eq('id', profileId);
    } catch (_) {
      // Leave the stored value alone rather than clearing it.
    }
  }

  // ── Deleting the account ──

  /// Removes the account and everything keyed to it, then signs out. Required
  /// by both app stores, and asked for by the client.
  Future<void> deleteAccount() async {
    await _removeOwnFolder('avatars');
    // Recommendations go with the profile row; their photographs do not.
    await _removeOwnFolder('posts');
    await _client.rpc('delete_own_account');
    await _client.auth.signOut();
    state = null;
  }

  /// Profile and recommendation photographs are files in storage, which
  /// deleting the account's rows does not reach — they stayed at their public
  /// address after the account was gone, though /delete-account says no
  /// personal data is kept. Every upload is a new file, so the whole folder
  /// goes, not just the current photograph.
  ///
  /// Done first, while the session still owns `avatars/<id>/` (00026) and
  /// `posts/<id>/` (00098). A failure here does not stop the deletion: the
  /// account is what the person asked to remove, and a leftover file is the
  /// lesser harm.
  Future<void> _removeOwnFolder(String name) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final folder = '$name/$uid';
      final files = await _client.storage
          .from('media')
          .list(path: folder, searchOptions: const SearchOptions(limit: 1000));
      if (files.isEmpty) return;
      await _client.storage.from('media').remove([for (final f in files) '$folder/${f.name}']);
    } catch (_) {}
  }
}
