import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/auth_service.dart';
import '../../domain/forum_user.dart';

export '../../domain/forum_user.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  return SupabaseAuthService();
});

class AuthState {
  final bool isLoggedIn;
  final bool isRestoring;
  final ForumUser user;

  const AuthState({
    this.isLoggedIn = false,
    this.isRestoring = false,
    this.user = ForumUser.signedOut,
  });
}

class AuthNotifier extends Notifier<AuthState> {
  AuthService get _service => ref.read(authServiceProvider);

  @override
  AuthState build() {
    Future.microtask(_restoreSession);
    return const AuthState(isRestoring: true);
  }

  Future<void> _restoreSession() async {
    try {
      final user = await _service.restoreSession();
      state = user == null
          ? const AuthState()
          : AuthState(isLoggedIn: true, user: user);
    } catch (_) {
      state = const AuthState();
    }
  }

  /// Signs in anonymously. Typing [kAdminCode] in either the username or the
  /// password/code field grants the admin role.
  Future<void> login({String? username, String? code}) async {
    final trimmed = username?.trim() ?? '';
    final isAdmin = trimmed.toLowerCase() == kAdminCode ||
        (code?.trim() ?? '') == kAdminCode;

    final String nickname;
    if (trimmed.isEmpty || trimmed.toLowerCase() == kAdminCode) {
      nickname = isAdmin ? 'admin' : generateStudentNickname();
    } else {
      nickname = trimmed.startsWith('u/') ? trimmed : 'u/$trimmed';
    }

    final user = await _service.signIn(nickname: nickname, asAdmin: isAdmin);
    state = AuthState(isLoggedIn: true, user: user);
  }

  Future<void> continueAsGuest() async {
    final user = await _service.signIn(
      nickname: generateStudentNickname(),
      asAdmin: false,
    );
    state = AuthState(isLoggedIn: true, user: user);
  }

  Future<void> logout() async {
    try {
      await _service.signOut();
    } finally {
      state = const AuthState();
    }
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

final currentUserProvider = Provider<ForumUser>((ref) {
  return ref.watch(authProvider.select((s) => s.user));
});
