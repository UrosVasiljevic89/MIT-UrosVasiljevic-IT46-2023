import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../models/models.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState {
  final AuthStatus status;
  final User? user;
  final String? error;

  const AuthState({
    required this.status,
    this.user,
    this.error,
  });

  AuthState copyWith({
    AuthStatus? status,
    User? user,
    String? error,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      error: error ?? this.error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier()
      : super(const AuthState(status: AuthStatus.unknown)) {
    _init();
  }

  Future<void> _init() async {
    final token = await apiClient.getToken();
    if (token == null) {
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }
    try {
      final userData = await apiClient.getMe();
      final user = User.fromJson(userData);
      state = AuthState(status: AuthStatus.authenticated, user: user);
    } catch (_) {
      await apiClient.clearToken();
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<bool> login(String email, String password) async {
    state = const AuthState(status: AuthStatus.unknown);
    try {
      final data = await apiClient.login(email, password);
      final token = data['token'] as String?;
      if (token == null) {
        state = const AuthState(
            status: AuthStatus.unauthenticated,
            error: 'Invalid response from server');
        return false;
      }
      await apiClient.setToken(token);
      final user = User.fromJson(data['user'] as Map<String, dynamic>);
      state = AuthState(status: AuthStatus.authenticated, user: user);
      return true;
    } catch (e) {
      String errorMsg = 'Login failed. Please check your credentials.';
      state = AuthState(
          status: AuthStatus.unauthenticated, error: errorMsg);
      return false;
    }
  }

  Future<void> refreshUser() async {
    if (state.status != AuthStatus.authenticated) return;
    try {
      final userData = await apiClient.getMe();
      final user = User.fromJson(userData);
      state = state.copyWith(user: user);
    } catch (_) {

    }
  }

  Future<void> logout() async {
    await apiClient.clearToken();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  Future<bool> requestPasswordReset(String email) async {
    try {
      await apiClient.requestPasswordReset(email);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> confirmPasswordReset(String token, String newPassword) async {
    try {
      await apiClient.confirmPasswordReset(token, newPassword);
      return true;
    } catch (_) {
      return false;
    }
  }
}

final authProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) => AuthNotifier());

final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(authProvider).user;
});
