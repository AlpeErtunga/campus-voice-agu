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

  Future<void> sendAguOtp(String email, {String? username}) {
    final trimmed = username?.trim() ?? '';
    final formatted = trimmed.isEmpty ? null : _formatNickname(trimmed);
    return _service.sendAguOtp(email, nickname: formatted);
  }

  Future<void> verifyAguOtp({
    required String email,
    required String token,
    String? username,
  }) async {
    _isManualAuthInProgress = true;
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
    } finally {
      _isManualAuthInProgress = false;
    }
  }

  Future<void> signInAnonymously({String? username}) async {
    _isManualAuthInProgress = true;
    try {
      final user = await _service.signInAnonymously(
        nickname: _formatNickname(username),
      );
      state = AuthState(isLoggedIn: true, user: user);
    } on BannedUserException {
      state = const AuthState(isBannedNotice: true);
      rethrow;
    } finally {
      _isManualAuthInProgress = false;
    }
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
