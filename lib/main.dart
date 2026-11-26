// IVF CARE – Fertility & Embryology Management ERP
// PREMIUM DUMMY DEMONSTRATION APPLICATION – fictional data only, not for clinical use.
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_scope.dart';
import 'data/repository.dart';
import 'ui/login_screen.dart';
import 'ui/shell.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppState? state;
  Object? error;
  try {
    final prefs = await SharedPreferences.getInstance();
    final repo = Repository(PrefsStore(prefs));
    await repo.init(); // safe: seeds only missing tables, never wipes
    state = AppState(repo);
    state.auth.restore(); // "Remember me"
  } catch (e) {
    error = e;
  }
  runApp(IvfCareApp(state: state, error: error));
}

class IvfCareApp extends StatelessWidget {
  final AppState? state;
  final Object? error;
  const IvfCareApp({super.key, required this.state, this.error});

  @override
  Widget build(BuildContext context) {
    final s = state;
    if (s == null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: Center(child: Text('Could not open local demo storage: $error'))),
      );
    }
    return AppScope(
      state: s,
      child: MaterialApp(
        title: 'IVF CARE – Fertility & Embryology ERP (Demo)',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const _Root(),
      ),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root();
  @override
  Widget build(BuildContext context) {
    final loggedIn = AppScope.of(context).user != null;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      child: loggedIn ? const AppShell(key: ValueKey('shell')) : const LoginScreen(key: ValueKey('login')),
    );
  }
}
