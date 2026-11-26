import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth/auth_service.dart';
import 'auth/roles.dart';
import 'data/repository.dart';
import 'data/store.dart';

/// SharedPreferences-backed store (Web → localStorage, Android → SharedPreferences).
class PrefsStore implements KeyValueStore {
  final SharedPreferences prefs;
  PrefsStore(this.prefs);
  @override
  String? getString(String key) => prefs.getString(key);
  @override
  Future<void> setString(String key, String value) async {
    await prefs.setString(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await prefs.remove(key);
  }
}

/// Bridges the pure-Dart repository's listeners to Flutter's Listenable.
class AppState extends ChangeNotifier {
  final Repository repo;
  final AuthService auth;
  AppState(this.repo) : auth = AuthService(repo) {
    repo.addListener(notifyListeners);
  }

  DemoAccount? get user => repo.user;
  Role get role => repo.role ?? Role.patient;
  bool can(String entityKey, Act act) => repo.can(entityKey, act);

  @override
  void dispose() {
    repo.removeListener(notifyListeners);
    super.dispose();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext context) =>
      (context.getElementForInheritedWidgetOfExactType<AppScope>()!.widget as AppScope).notifier!;
}
