import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/forum_user.dart';

class BannedUserException implements Exception {
  const BannedUserException();
}

const List<String> _avatarColors = [
  '#FF5722',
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
    _avatarColors[id.hashCode.abs() % _avatarColors.length];

bool isValidAguEmail(String email) {
  final lower = email.trim().toLowerCase();
  return lower.endsWith('@agu.edu.tr') || lower.endsWith('@ogr.agu.edu.tr');
}

/// Abstraction over authentication so the app runs against Supabase
/// while tests run offline with [LocalAuthService].
abstract class AuthService {
  /// Emits when the underlying auth session changes (e.g. Magic Link callback
  /// completing sign-in or session sign-out).
  Stream<void> get onAuthStateChanged;

  /// Returns the signed-in user if a previous session exists.
  /// Throws [BannedUserException] if the user is banned.
  Future<ForumUser?> restoreSession();

  /// Sends a Magic Link / OTP to an institutional `@agu.edu.tr` / `@ogr.agu.edu.tr` email.
  Future<void> sendAguOtp(String email, {String? nickname});

  /// Verifies the OTP and signs in. Never writes the email to `profiles`.
  Future<ForumUser> verifyAguOtp({
    required String email,
    required String token,
    required String nickname,
  });

  /// Quick anonymous / demo sign-in (`is_verified_agu: false`).
  Future<ForumUser> signInAnonymously({
    required String nickname,
  });

  Future<void> signOut();
}

/// Supabase Auth (Email OTP + Anonymous Auth) backed by `profiles` table.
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

  @override
  Future<ForumUser?> restoreSession() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final profile = await _client
        .from('profiles')
        .select('id, nickname, role, is_verified_agu, is_banned')
        .eq('id', user.id)
        .maybeSingle();

    if (profile == null) {
      final prefs = await SharedPreferences.getInstance();
      final savedNick = prefs.getString(_pendingNicknameKey);
      if (savedNick != null) {
        await prefs.remove(_pendingNicknameKey);
      }
      final nickname = (savedNick != null && savedNick.trim().isNotEmpty)
          ? savedNick.trim()
          : generateStudentNickname();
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
    );
  }

  String _webRedirectUrl() {
    final path =
        Uri.base.path.endsWith('/') ? Uri.base.path : '${Uri.base.path}/';
    return '${Uri.base.origin}$path';
  }

  @override
  Future<void> sendAguOtp(String email, {String? nickname}) async {
    if (nickname != null && nickname.trim().isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_pendingNicknameKey, nickname.trim());
    }
    await _client.auth.signInWithOtp(
      email: email.trim().toLowerCase(),
      shouldCreateUser: true,
      emailRedirectTo: kIsWeb ? _webRedirectUrl() : null,
    );
  }

  @override
  Future<ForumUser> verifyAguOtp({
    required String email,
    required String token,
    required String nickname,
  }) async {
    final response = await _client.auth.verifyOTP(
      email: email.trim().toLowerCase(),
      token: token.trim(),
      type: OtpType.email,
    );
    final user = response.user ?? _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('OTP verification failed');
    }
    return _syncProfile(
      id: user.id,
      nickname: nickname,
      isVerifiedAgu: true,
    );
  }

  @override
  Future<ForumUser> signInAnonymously({
    required String nickname,
  }) async {
    var user = _client.auth.currentUser;
    if (user == null) {
      final response = await _client.auth.signInAnonymously();
      user = response.user;
    }
    if (user == null) {
      throw const AuthException('Anonymous sign-in failed');
    }
    return _syncProfile(
      id: user.id,
      nickname: nickname,
      isVerifiedAgu: false,
    );
  }

  /// Creates or updates `profiles` WITHOUT overwriting existing `role` or
  /// downgrading `is_verified_agu`. Never stores any email address.
  Future<ForumUser> _syncProfile({
    required String id,
    required String nickname,
    required bool isVerifiedAgu,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final existing = await _client
        .from('profiles')
        .select('id, nickname, role, is_verified_agu, is_banned')
        .eq('id', id)
        .maybeSingle();

    if (existing != null) {
      if (existing['is_banned'] == true) {
        await _client.auth.signOut();
        throw const BannedUserException();
      }

      final preservedRole = (existing['role'] as String?) ?? 'student';
      final existingVerified = existing['is_verified_agu'] == true;

      // Only update safe fields so strict RLS policies locking `role` and
      // `is_verified_agu` never reject the update.
      final updates = <String, dynamic>{
        'nickname': nickname,
        'avatar_color': avatarColorFor(id),
        'rules_accepted_at': nowIso,
      };

      await _client.from('profiles').update(updates).eq('id', id);

      return ForumUser(
        id: id,
        username: nickname,
        isAdmin: preservedRole == 'admin',
        isVerifiedAgu: existingVerified,
      );
    }

    await _client.from('profiles').insert({
      'id': id,
      'nickname': nickname,
      'role': 'student',
      'is_verified_agu': isVerifiedAgu,
      'avatar_color': avatarColorFor(id),
      'rules_accepted_at': nowIso,
    });

    return ForumUser(
      id: id,
      username: nickname,
      isAdmin: false,
      isVerifiedAgu: isVerifiedAgu,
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
  final StreamController<void> _authController =
      StreamController<void>.broadcast();
  String? _pendingNickname;

  LocalAuthService({
    this.presetUser,
    this.nextUserIsAdmin = false,
    this.nextUserIsBanned = false,
  });

  @override
  Stream<void> get onAuthStateChanged => _authController.stream;

  /// Simulates clicking the Magic Link sent to an `@agu.edu.tr` email.
  void completeMagicLinkSignIn() {
    final nickname = _pendingNickname ?? generateStudentNickname();
    _pendingNickname = null;
    presetUser = ForumUser(
      id: 'local_verified_$nickname',
      username: nickname,
      isAdmin: nextUserIsAdmin,
      isVerifiedAgu: true,
    );
    _authController.add(null);
  }

  @override
  Future<ForumUser?> restoreSession() async {
    if (nextUserIsBanned) {
      throw const BannedUserException();
    }
    return presetUser;
  }

  @override
  Future<void> sendAguOtp(String email, {String? nickname}) async {
    _pendingNickname = nickname;
  }

  @override
  Future<ForumUser> verifyAguOtp({
    required String email,
    required String token,
    required String nickname,
  }) async {
    if (nextUserIsBanned) {
      throw const BannedUserException();
    }
    return ForumUser(
      id: 'local_verified_$nickname',
      username: nickname,
      isAdmin: nextUserIsAdmin,
      isVerifiedAgu: true,
    );
  }

  @override
  Future<ForumUser> signInAnonymously({
    required String nickname,
  }) async {
    if (nextUserIsBanned) {
      throw const BannedUserException();
    }
    return ForumUser(
      id: 'local_demo_$nickname',
      username: nickname,
      isAdmin: nextUserIsAdmin,
      isVerifiedAgu: false,
    );
  }

  @override
  Future<void> signOut() async {
    presetUser = null;
  }
}
