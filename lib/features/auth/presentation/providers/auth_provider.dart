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
  final bool isBannedNotice;
  final ForumUser user;

  const AuthState({
    this.isLoggedIn = false,
    this.isRestoring = false,
    this.isBannedNotice = false,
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
    } on BannedUserException {
      state = const AuthState(isBannedNotice: true);
    } catch (_) {
      state = const AuthState();
    }
  }

  String _formatNickname(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return generateStudentNickname();
    return trimmed.startsWith('u/') ? trimmed : 'u/$trimmed';
  }

  Future<void> sendAguOtp(String email) {
    return _service.sendAguOtp(email);
  }

  Future<void> verifyAguOtp({
    required String email,
    required String token,
    String? username,
  }) async {
    try {
      final user = await _service.verifyAguOtp(
        email: email,
        token: token,
        nickname: _formatNickname(username),
      );
      state = AuthState(isLoggedIn: true, user: user);
    } on BannedUserException {
      state = const AuthState(isBannedNotice: true);
      rethrow;
    }
  }

  Future<void> signInAnonymously({String? username}) async {
    try {
      final user = await _service.signInAnonymously(
        nickname: _formatNickname(username),
      );
      state = AuthState(isLoggedIn: true, user: user);
    } on BannedUserException {
      state = const AuthState(isBannedNotice: true);
      rethrow;
    }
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
