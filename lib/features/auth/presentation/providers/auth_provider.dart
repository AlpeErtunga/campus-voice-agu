import 'dart:async';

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
  final String? errorMessage;
  final ForumUser user;

  const AuthState({
    this.isLoggedIn = false,
    this.isRestoring = false,
    this.isBannedNotice = false,
    this.errorMessage,
    this.user = ForumUser.signedOut,
  });
}

class AuthNotifier extends Notifier<AuthState> {
  AuthService get _service => ref.read(authServiceProvider);
  bool _isManualAuthInProgress = false;

  @override
  AuthState build() {
    final StreamSubscription<void> sub = _service.onAuthStateChanged.listen(
      (_) {
        if (!_isManualAuthInProgress) {
          _restoreSession();
        }
      },
    );
    ref.onDispose(sub.cancel);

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
    } catch (e) {
      state = AuthState(errorMessage: '$e');
    }
  }

  String _formatNickname(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return generateStudentNickname();
    return trimmed.startsWith('u/') ? trimmed : 'u/$trimmed';
  }

  /// Returns `true` if the user is signed in immediately, or `false` if they
  /// need to confirm their email first.
  Future<bool> signUp({
    required String email,
    required String password,
    String? username,
  }) async {
    _isManualAuthInProgress = true;
    try {
      final result = await _service.signUpWithEmail(
        email: email,
        password: password,
        nickname: _formatNickname(username),
      );
      if (result.user != null) {
        state = AuthState(isLoggedIn: true, user: result.user!);
        return true;
      }
      return false;
    } on BannedUserException {
      state = const AuthState(isBannedNotice: true);
      rethrow;
    } finally {
      _isManualAuthInProgress = false;
    }
  }

  Future<void> signIn({
    required String identifier,
    required String password,
  }) async {
    _isManualAuthInProgress = true;
    try {
      final user = await _service.signInWithPassword(
        identifier: identifier,
        password: password,
      );
      state = AuthState(isLoggedIn: true, user: user);
    } on BannedUserException {
      state = const AuthState(isBannedNotice: true);
      rethrow;
    } finally {
      _isManualAuthInProgress = false;
    }
  }

  Future<void> resetPassword(String identifier) {
    return _service.resetPassword(identifier);
  }

  Future<void> updateNickname(String rawNickname) async {
    final formatted = _formatNickname(rawNickname);
    final updated = await _service.updateNickname(formatted);
    state = AuthState(isLoggedIn: true, user: updated);
  }

  Future<void> updateAvatarColor(String hexColor) async {
    final updated = await _service.updateAvatarColor(hexColor);
    state = AuthState(isLoggedIn: true, user: updated);
  }

  Future<void> changePassword({required String newPassword}) {
    return _service.changePassword(newPassword: newPassword);
  }

  Future<void> logout() async {
    _isManualAuthInProgress = true;
    try {
      await _service.signOut();
    } finally {
      _isManualAuthInProgress = false;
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
