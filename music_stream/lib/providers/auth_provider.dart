import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user.dart';
import '../repositories/auth_repository.dart';
import '../services/storage/hive_service.dart';
import 'core_providers.dart';

final authRepositoryProvider = Provider<AuthRepository>(
    (ref) => AuthRepository(ref.watch(apiClientProvider)));

/// Auth lifecycle states for the router redirect.
enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState {
  const AuthState({this.status = AuthStatus.unknown, this.user});

  final AuthStatus status;
  final User? user;

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isKnown => status != AuthStatus.unknown;

  AuthState copyWith({AuthStatus? status, User? user}) =>
      AuthState(status: status ?? this.status, user: user ?? this.user);
}

/// Holds the current session. Seeds optimistically from the cached token, then
/// verifies against the backend in the background.
class AuthController extends StateNotifier<AuthState> {
  AuthController(this._repo) : super(const AuthState()) {
    _bootstrap();
  }

  final AuthRepository _repo;

  Future<void> _bootstrap() async {
    // Respect the "remember me" choice: if the user opted out, drop any cached
    // token on a fresh launch so they land on the login screen.
    if (_repo.hasToken && !HiveService.instance.rememberMe) {
      await _repo.logout();
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }

    final cached = _repo.cachedUser;
    if (_repo.hasToken && cached != null) {
      // Optimistic: trust the cache so the app opens straight to home.
      state = AuthState(status: AuthStatus.authenticated, user: cached);
      // Verify quietly; only log out on an explicit invalid-token (401) result.
      final verified = await _repo.verify();
      if (verified == null) {
        state = const AuthState(status: AuthStatus.unauthenticated);
      } else {
        state = AuthState(status: AuthStatus.authenticated, user: verified);
      }
    } else {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<void> login(String email, String password,
      {bool remember = true}) async {
    final user =
        await _repo.login(email: email, password: password, remember: remember);
    state = AuthState(status: AuthStatus.authenticated, user: user);
  }

  Future<void> register(String email, String name, String password,
      {bool remember = true}) async {
    final user = await _repo.register(
        email: email, name: name, password: password, remember: remember);
    state = AuthState(status: AuthStatus.authenticated, user: user);
  }

  Future<void> logout() async {
    await _repo.logout();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

final authProvider = StateNotifierProvider<AuthController, AuthState>(
    (ref) => AuthController(ref.watch(authRepositoryProvider)));

/// Plain [Listenable] adapter so GoRouter can refresh on auth changes.
class AuthRouterRefresh extends ChangeNotifier {
  AuthRouterRefresh(this._ref) {
    _ref.listen<AuthState>(authProvider, (_, __) => notifyListeners());
  }
  final Ref _ref;
}

final authRouterRefreshProvider =
    Provider<AuthRouterRefresh>((ref) => AuthRouterRefresh(ref));
