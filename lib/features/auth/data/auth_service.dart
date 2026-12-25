import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/forum_user.dart';

class BannedUserException implements Exception {
  const BannedUserException();
}

class SignUpResult {
  final ForumUser? user;
  final bool needsEmailConfirmation;

  const SignUpResult({
    this.user,
    this.needsEmailConfirmation = false,
  });
}

const List<String> kAvatarColorPalette = [
  '#D1242A',
  '#2196F3',
  '#009688',
  '#9C27B0',
  '#FF9800',
  '#3F51B5',
  '#E91E63',
  '#4CAF50',
];

String generateStudentNickname() =>
    'u/AGU_Ogrenci_${100 + Random().nextInt(900)}';

String avatarColorFor(String id) =>
    kAvatarColorPalette[id.hashCode.abs() % kAvatarColorPalette.length];

bool isValidAguEmail(String email) {
  final lower = email.trim().toLowerCase();
  return lower.endsWith('@agu.edu.tr') || lower.endsWith('@ogr.agu.edu.tr');
}

/// Abstraction over authentication so the app runs against Supabase
/// while tests run offline with [LocalAuthService].
abstract class AuthService {
  Stream<void> get onAuthStateChanged;

  /// Returns the signed-in user if a previous session exists.
  /// Throws [BannedUserException] if the user is banned.
  Future<ForumUser?> restoreSession();

  /// Creates an account with an institutional `@agu.edu.tr` / `@ogr.agu.edu.tr`
  /// email, password, and chosen nickname. Email is never written to `profiles`.
  Future<SignUpResult> signUpWithEmail({
    required String email,
    required String password,
    required String nickname,
  });

  /// Signs in with either an `@agu.edu.tr` email OR a username/nickname + password.
  Future<ForumUser> signInWithPassword({
    required String identifier,
    required String password,
  });

  /// Sends a password reset email for the given email or username.
  Future<void> resetPassword(String identifier);

  /// Updates the current user's display nickname in `profiles`.
  Future<ForumUser> updateNickname(String newNickname);

  /// Updates the current user's avatar color (`#RRGGBB`) in `profiles`.
  Future<ForumUser> updateAvatarColor(String hexColor);

  /// Changes the currently signed-in user's password.
  Future<void> changePassword({required String newPassword});

  Future<void> signOut();
}

/// Supabase Email+Password Auth backed by `profiles` table.
/// Roles (`admin` / `student`) are read exclusively from `profiles.role` and
/// are never overwritten from the client.
class SupabaseAuthService implements AuthService {
  static const String _pendingNicknameKey = 'pending_agu_nickname';
  SupabaseClient get _client => Supabase.instance.client;

  @override
  Stream<void> get onAuthStateChanged => _client.auth.onAuthStateChange
      .where(
        (data) =>
            data.event == AuthChangeEvent.initialSession ||
            data.event == AuthChangeEvent.signedIn ||
            data.event == AuthChangeEvent.signedOut ||
            data.event == AuthChangeEvent.tokenRefreshed,
      )
      .map((_) {});

  String _webRedirectUrl() {
    final path =
        Uri.base.path.endsWith('/') ? Uri.base.path : '${Uri.base.path}/';
    return '${Uri.base.origin}$path';
  }

  @override
  Future<ForumUser?> restoreSession() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final profile = await _client
        .from('profiles')
        .select('id, nickname, role, is_verified_agu, is_banned, avatar_color')
        .eq('id', user.id)
        .maybeSingle();

    if (profile == null) {
      final prefs = await SharedPreferences.getInstance();
      final savedNick = prefs.getString(_pendingNicknameKey);
      if (savedNick != null) {
        await prefs.remove(_pendingNicknameKey);
      }
      final metaNick = user.userMetadata?['nickname'] as String?;
      final nickname = (savedNick != null && savedNick.trim().isNotEmpty)
          ? savedNick.trim()
          : (metaNick != null && metaNick.trim().isNotEmpty
              ? metaNick.trim()
              : generateStudentNickname());

      return _syncProfile(
        id: user.id,
        nickname: nickname,
        isVerifiedAgu: user.email != null && isValidAguEmail(user.email!),
      );
    }

    if (profile['is_banned'] == true) {
      await _client.auth.signOut();
      throw const BannedUserException();
    }

    return ForumUser(
      id: user.id,
      username: (profile['nickname'] as String?) ?? generateStudentNickname(),
      isAdmin: profile['role'] == 'admin',
      isVerifiedAgu: profile['is_verified_agu'] == true,
      avatarColor: (profile['avatar_color'] as String?) ?? '',
    );
  }

  @override
  Future<SignUpResult> signUpWithEmail({
    required String email,
    required String password,
    required String nickname,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingNicknameKey, nickname);

    final response = await _client.auth.signUp(
      email: normalizedEmail,
      password: password,
      emailRedirectTo: kIsWeb ? _webRedirectUrl() : null,
      data: {'nickname': nickname},
    );

    // If email confirmation is enabled in Supabase, session will be null until
    // the user clicks the confirmation link.
    if (response.session == null) {
      return const SignUpResult(needsEmailConfirmation: true);
    }

    final user = response.user ?? _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Sign up failed');
    }

    await prefs.remove(_pendingNicknameKey);
    final forumUser = await _syncProfile(
      id: user.id,
      nickname: nickname,
      isVerifiedAgu: isValidAguEmail(normalizedEmail),
    );
    return SignUpResult(user: forumUser);
  }

  Future<String> _resolveEmail(String identifier) async {
    final trimmed = identifier.trim();
    if (trimmed.contains('@')) {
      return trimmed.toLowerCase();
    }
    final resolved = await _client.rpc(
      'resolve_login_email',
      params: {'p_identifier': trimmed},
    );
    if (resolved is String && resolved.isNotEmpty) {
      return resolved.toLowerCase();
    }
    throw const AuthException('User not found for that username');
  }

  @override
  Future<ForumUser> signInWithPassword({
    required String identifier,
    required String password,
  }) async {
    final normalizedEmail = await _resolveEmail(identifier);
    final response = await _client.auth.signInWithPassword(
      email: normalizedEmail,
      password: password,
    );
    final user = response.user ?? _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Sign in failed');
    }

    final metaNick = user.userMetadata?['nickname'] as String?;
    return _syncProfile(
      id: user.id,
      nickname: (metaNick != null && metaNick.trim().isNotEmpty)
          ? metaNick.trim()
          : null,
      isVerifiedAgu: isValidAguEmail(normalizedEmail),
    );
  }

  @override
  Future<void> resetPassword(String identifier) async {
    final email = await _resolveEmail(identifier);
    await _client.auth.resetPasswordForEmail(
      email,
      redirectTo: kIsWeb ? _webRedirectUrl() : null,
    );
  }

  @override
  Future<ForumUser> updateNickname(String newNickname) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Not signed in');
    }
    await _client
        .from('profiles')
        .update({'nickname': newNickname})
        .eq('id', user.id);

    final restored = await restoreSession();
    return restored ??
        ForumUser(id: user.id, username: newNickname, isVerifiedAgu: true);
  }

  @override
  Future<ForumUser> updateAvatarColor(String hexColor) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Not signed in');
    }
    await _client
        .from('profiles')
        .update({'avatar_color': hexColor})
        .eq('id', user.id);

    final restored = await restoreSession();
    return restored ??
        ForumUser(
          id: user.id,
          username: generateStudentNickname(),
          isVerifiedAgu: true,
          avatarColor: hexColor,
        );
  }

  @override
  Future<void> changePassword({required String newPassword}) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Not signed in');
    }
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  /// Creates or reads `profiles` WITHOUT overwriting existing `role` or
  /// `is_verified_agu`. Never stores any email address.
  Future<ForumUser> _syncProfile({
    required String id,
    String? nickname,
    required bool isVerifiedAgu,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final existing = await _client
        .from('profiles')
        .select('id, nickname, role, is_verified_agu, is_banned, avatar_color')
        .eq('id', id)
        .maybeSingle();

    if (existing != null) {
      if (existing['is_banned'] == true) {
        await _client.auth.signOut();
        throw const BannedUserException();
      }

      final preservedRole = (existing['role'] as String?) ?? 'student';
      final existingVerified = existing['is_verified_agu'] == true;
      final existingNickname =
          (existing['nickname'] as String?) ?? generateStudentNickname();

      return ForumUser(
        id: id,
        username: existingNickname,
        isAdmin: preservedRole == 'admin',
        isVerifiedAgu: existingVerified,
        avatarColor: (existing['avatar_color'] as String?) ?? '',
      );
    }

    final finalNickname = (nickname != null && nickname.trim().isNotEmpty)
        ? nickname.trim()
        : generateStudentNickname();
    final color = avatarColorFor(id);

    await _client.from('profiles').insert({
      'id': id,
      'nickname': finalNickname,
      'role': 'student',
      'is_verified_agu': isVerifiedAgu,
      'avatar_color': color,
      'rules_accepted_at': nowIso,
    });

    return ForumUser(
      id: id,
      username: finalNickname,
      isAdmin: false,
      isVerifiedAgu: isVerifiedAgu,
      avatarColor: color,
    );
  }

  @override
  Future<void> signOut() => _client.auth.signOut();
}

/// Offline auth service for unit & widget tests.
class LocalAuthService implements AuthService {
  ForumUser? presetUser;
  bool nextUserIsAdmin;
  bool nextUserIsBanned;
  String? lastChangedPassword;
  final Map<String, ForumUser> _accounts = {};

  LocalAuthService({
    this.presetUser,
    this.nextUserIsAdmin = false,
    this.nextUserIsBanned = false,
  });

  @override
  Stream<void> get onAuthStateChanged => const Stream<void>.empty();

  @override
  Future<ForumUser?> restoreSession() async {
    if (nextUserIsBanned) {
      throw const BannedUserException();
    }
    return presetUser;
  }

  void _syncAccount(ForumUser updated) {
    final keysToUpdate = _accounts.entries
        .where((e) => e.value.id == updated.id)
        .map((e) => e.key)
        .toList();
    for (final k in keysToUpdate) {
      _accounts[k] = updated;
    }
  }

  @override
  Future<SignUpResult> signUpWithEmail({
    required String email,
    required String password,
    required String nickname,
  }) async {
    if (nextUserIsBanned) {
      throw const BannedUserException();
    }
    final id = 'local_${email.trim().toLowerCase()}';
    final user = ForumUser(
      id: id,
      username: nickname,
      isAdmin: nextUserIsAdmin,
      isVerifiedAgu: isValidAguEmail(email),
      avatarColor: avatarColorFor(id),
    );
    _accounts[email.trim().toLowerCase()] = user;
    presetUser = user;
    return SignUpResult(user: user);
  }

  @override
  Future<ForumUser> signInWithPassword({
    required String identifier,
    required String password,
  }) async {
    if (nextUserIsBanned) {
      throw const BannedUserException();
    }
    final key = identifier.trim().toLowerCase();
    ForumUser? existing = _accounts[key];
    if (existing == null && !key.contains('@')) {
      for (final acc in _accounts.values) {
        final lowerNick = acc.username.toLowerCase();
        if (lowerNick == key || lowerNick == 'u/$key') {
          existing = acc;
          break;
        }
      }
    }
    final id = 'local_$key';
    final user = existing != null
        ? ForumUser(
            id: existing.id,
            username: existing.username,
            isAdmin: nextUserIsAdmin || existing.isAdmin,
            isVerifiedAgu: existing.isVerifiedAgu,
            avatarColor: existing.avatarColor.isNotEmpty
                ? existing.avatarColor
                : avatarColorFor(existing.id),
          )
        : ForumUser(
            id: id,
            username: key.contains('@')
                ? 'u/${key.split('@').first}'
                : (key.startsWith('u/') ? key : 'u/$key'),
            isAdmin: nextUserIsAdmin,
            isVerifiedAgu: !key.contains('@') || isValidAguEmail(key),
            avatarColor: avatarColorFor(id),
          );
    _accounts[key] = user;
    presetUser = user;
    return user;
  }

  @override
  Future<void> resetPassword(String identifier) async {}

  @override
  Future<ForumUser> updateNickname(String newNickname) async {
    final current = presetUser ?? ForumUser.signedOut;
    final updated = ForumUser(
      id: current.id,
      username: newNickname,
      isAdmin: current.isAdmin,
      isVerifiedAgu: current.isVerifiedAgu,
      avatarColor: current.avatarColor,
    );
    _syncAccount(updated);
    presetUser = updated;
    return updated;
  }

  @override
  Future<ForumUser> updateAvatarColor(String hexColor) async {
    final current = presetUser ?? ForumUser.signedOut;
    final updated = ForumUser(
      id: current.id,
      username: current.username,
      isAdmin: current.isAdmin,
      isVerifiedAgu: current.isVerifiedAgu,
      avatarColor: hexColor,
    );
    _syncAccount(updated);
    presetUser = updated;
    return updated;
  }

  @override
  Future<void> changePassword({required String newPassword}) async {
    lastChangedPassword = newPassword;
  }

  @override
  Future<void> signOut() async {
    presetUser = null;
  }
}
