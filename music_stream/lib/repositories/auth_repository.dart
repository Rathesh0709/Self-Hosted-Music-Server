import '../core/errors/exceptions.dart';
import '../models/user.dart';
import '../services/api/api_client.dart';
import '../services/storage/hive_service.dart';

/// Auth backed by the backend's /auth endpoints, persisting the token + user
/// to Hive so sessions survive restarts.
class AuthRepository {
  AuthRepository(this._api);
  final ApiClient _api;

  static const _register = '/auth/register';
  static const _login = '/auth/login';
  static const _me = '/auth/me';

  /// The locally-cached user (set after a successful login/register).
  User? get cachedUser {
    final raw = HiveService.instance.authUser;
    return raw == null ? null : User.fromJson(raw);
  }

  bool get hasToken =>
      (HiveService.instance.authToken ?? '').isNotEmpty;

  Future<User> register({
    required String email,
    required String name,
    required String password,
    bool remember = true,
  }) async {
    await HiveService.instance.setRememberMe(remember);
    final res = await _api.postMap(_register, body: {
      'email': email,
      'name': name,
      'password': password,
    });
    return _persist(res);
  }

  Future<User> login({
    required String email,
    required String password,
    bool remember = true,
  }) async {
    await HiveService.instance.setRememberMe(remember);
    final res = await _api.postMap(_login, body: {
      'email': email,
      'password': password,
    });
    return _persist(res);
  }

  /// Validates the persisted token against the server.
  ///
  /// Returns the user on success. Returns null ONLY when the token is genuinely
  /// invalid (HTTP 401), in which case it's cleared. On a network/transient
  /// error we keep trusting the cached user so a brief outage doesn't log the
  /// user out.
  Future<User?> verify() async {
    if (!hasToken) return null;
    try {
      final map = await _api.getMap(_me);
      final user = User.fromJson(map);
      // Refresh the cached user.
      await HiveService.instance
          .saveAuth(HiveService.instance.authToken!, user.toJson());
      return user;
    } on ServerException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await HiveService.instance.clearAuth();
        return null;
      }
      // Other server errors (5xx etc.) — keep the cached session.
      return cachedUser;
    } catch (_) {
      // Network/timeout/parse errors — keep the cached session.
      return cachedUser;
    }
  }

  Future<void> logout() => HiveService.instance.clearAuth();

  Future<User> _persist(Map<String, dynamic> res) async {
    final token = res['token']?.toString() ?? '';
    final userMap = (res['user'] is Map)
        ? (res['user'] as Map).cast<String, dynamic>()
        : <String, dynamic>{};
    final user = User.fromJson(userMap);
    if (token.isNotEmpty) {
      await HiveService.instance.saveAuth(token, user.toJson());
    }
    return user;
  }
}
