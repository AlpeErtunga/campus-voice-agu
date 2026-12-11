import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/forum_user.dart';

/// Special code that grants the admin role at sign-in.
const String kAdminCode = 'admin_agu';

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

/// Abstraction over authentication so the app can run against Supabase
/// while tests run fully offline with [LocalAuthService].
abstract class AuthService {
  /// Returns the signed-in user if a previous session exists.
  Future<ForumUser?> restoreSession();

  Future<ForumUser> signIn({
    required String nickname,
    required bool asAdmin,
  });

  Future<void> signOut();
}

/// Supabase Anonymous Auth + `profiles` table (id, nickname, role, avatar_color).
class SupabaseAuthService implements AuthService {
  SupabaseClient get _client => Supabase.instance.client;

  @override
  Future<ForumUser?> restoreSession() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final profile = await _client
        .from('profiles')
        .select('id, nickname, role')
        .eq('id', user.id)
        .maybeSingle();

    if (profile == null) {
      return _upsertProfile(user.id, generateStudentNickname(), 'student');
    }

    return ForumUser(
      id: user.id,
      username: (profile['nickname'] as String?) ?? generateStudentNickname(),
      isAdmin: profile['role'] == 'admin',
    );
  }

  @override
  Future<ForumUser> signIn({
    required String nickname,
    required bool asAdmin,
  }) async {
    var user = _client.auth.currentUser;
    if (user == null) {
      final response = await _client.auth.signInAnonymously();
      user = response.user;
    }
    if (user == null) {
      throw const AuthException('Anonymous sign-in failed');
    }
    return _upsertProfile(user.id, nickname, asAdmin ? 'admin' : 'student');
  }

  Future<ForumUser> _upsertProfile(
    String id,
    String nickname,
    String role,
  ) async {
    await _client.from('profiles').upsert({
      'id': id,
      'nickname': nickname,
      'role': role,
      'avatar_color': avatarColorFor(id),
    });
    return ForumUser(id: id, username: nickname, isAdmin: role == 'admin');
  }

  @override
  Future<void> signOut() => _client.auth.signOut();
}

/// Offline auth used by tests and local-only runs.
class LocalAuthService implements AuthService {
  @override
  Future<ForumUser?> restoreSession() async => null;

  @override
  Future<ForumUser> signIn({
    required String nickname,
    required bool asAdmin,
  }) async {
    return ForumUser(
      id: 'local_$nickname',
      username: nickname,
      isAdmin: asAdmin,
    );
  }

  @override
  Future<void> signOut() async {}
}
