// Local mock authentication – username + password only (DEMO).
// No email / phone / OTP / registration / external auth.
import '../data/repository.dart';
import 'roles.dart';

class AuthService {
  static const _sessionKey = '${Repository.prefix}session';
  static const _lastUserKey = '${Repository.prefix}lastUser';
  final Repository repo;
  AuthService(this.repo);

  static String? validateUsername(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return 'Enter your username';
    if (s.contains('@')) return 'Use your username – email login is not supported';
    if (!RegExp(r'^[a-zA-Z0-9_.]{3,30}$').hasMatch(s)) return 'Username must be 3–30 letters or digits';
    return null;
  }

  static String? validatePassword(String? v) {
    final s = v ?? '';
    if (s.isEmpty) return 'Enter your password';
    if (s.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  /// Returns an error message, or null on success.
  Future<String?> login(String username, String password, {bool remember = false}) async {
    final uErr = validateUsername(username) ?? validatePassword(password);
    if (uErr != null) return uErr;
    final u = username.trim().toLowerCase();
    DemoAccount? acc;
    for (final a in demoAccounts) {
      if (a.username == u) acc = a;
    }
    if (acc == null || acc.password != password) return 'Invalid username or password';
    repo.setUser(acc);
    // Only the username is remembered – never the password.
    if (remember) {
      await repo.store.setString(_sessionKey, acc.username);
    } else {
      await repo.store.remove(_sessionKey);
    }
    await repo.store.setString(_lastUserKey, acc.username);
    return null;
  }

  /// Restores a "Remember me" session, if any.
  bool restore() {
    final u = repo.store.getString(_sessionKey);
    if (u == null) return false;
    for (final a in demoAccounts) {
      if (a.username == u) {
        repo.setUser(a);
        return true;
      }
    }
    return false;
  }

  String? get rememberedUsername => repo.store.getString(_sessionKey) ?? repo.store.getString(_lastUserKey);

  Future<void> logout() async {
    await repo.store.remove(_sessionKey);
    repo.setUser(null);
  }
}
