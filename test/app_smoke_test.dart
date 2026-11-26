// UI smoke test: every demo role logs in, opens every module it can see, and
// (for the super admin) opens a detail screen and the add/edit form of every
// entity – at desktop and phone sizes. Any exception or layout overflow fails.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ivf_care/app_scope.dart';
import 'package:ivf_care/auth/roles.dart';
import 'package:ivf_care/data/entities.dart';
import 'package:ivf_care/data/repository.dart';
import 'package:ivf_care/data/store.dart';
import 'package:ivf_care/main.dart';
import 'package:ivf_care/ui/entity_detail.dart';
import 'package:ivf_care/ui/entity_form.dart';
import 'package:ivf_care/ui/nav.dart';

Future<AppState> _boot(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final repo = Repository(MemoryStore());
  await repo.init();
  final state = AppState(repo);
  await tester.pumpWidget(IvfCareApp(state: state));
  await tester.pump(const Duration(milliseconds: 800));
  return state;
}

Future<void> _settle(WidgetTester tester) async {
  // Login/tank animations repeat forever, so pump fixed frames instead of pumpAndSettle.
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

Future<void> _finish(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 3));
}

void main() {
  for (final size in const [Size(1440, 960), Size(390, 844)]) {
    testWidgets('all roles × all visible modules render (${size.width.toInt()}px)', (tester) async {
      final state = await _boot(tester, size);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('DEMONSTRATION-ONLY CREDENTIALS'), findsOneWidget);

      for (final a in demoAccounts) {
        expect(await state.auth.login(a.username, a.password), isNull, reason: a.username);
        await _settle(tester);
        final mods = visibleModules(state.repo);
        expect(mods.first.key, 'dashboard');
        for (final m in mods) {
          Nav.go(m.key);
          await _settle(tester);
          expect(tester.takeException(), isNull, reason: '${a.username} → ${m.key}');
        }
        Nav.go('dashboard');
        await state.auth.logout();
        await _settle(tester);
        expect(find.text('Sign In'), findsOneWidget);
      }
      await _finish(tester);
    });

    testWidgets('admin opens detail + form for every entity (${size.width.toInt()}px)', (tester) async {
      final state = await _boot(tester, size);
      await state.auth.login('admin', 'Admin@123');
      await _settle(tester);
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      for (final e in allEntities) {
        final rows = state.repo.list(e.key);
        expect(rows, isNotEmpty, reason: e.key);
        final id = '${rows.first['id']}';
        nav.push(MaterialPageRoute<void>(builder: (_) => EntityDetailScreen(entityKey: e.key, id: id)));
        await _settle(tester);
        expect(tester.takeException(), isNull, reason: 'detail ${e.key}');
        nav.pop();
        await _settle(tester);
        if (e.key == 'patients') continue;
        nav.push(MaterialPageRoute<void>(builder: (_) => EntityFormScreen(entityKey: e.key, existing: rows.first)));
        await _settle(tester);
        expect(tester.takeException(), isNull, reason: 'edit form ${e.key}');
        nav.pop();
        await _settle(tester);
        nav.push(MaterialPageRoute<void>(builder: (_) => EntityFormScreen(entityKey: e.key)));
        await _settle(tester);
        expect(tester.takeException(), isNull, reason: 'new form ${e.key}');
        nav.pop();
        await _settle(tester);
      }
      await _finish(tester);
    });
  }

  testWidgets('login form validates and rejects bad credentials', (tester) async {
    await _boot(tester, const Size(1280, 900));
    await tester.tap(find.text('Sign In'));
    await _settle(tester);
    expect(find.text('Enter your username'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'admin');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong-password');
    await tester.tap(find.text('Sign In'));
    await _settle(tester);
    expect(find.text('Invalid username or password'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(1), 'Admin@123');
    await tester.tap(find.text('Sign In'));
    await _settle(tester);
    expect(find.text('Sign In'), findsNothing);
    expect(find.text('Total Registered Couples'), findsOneWidget);
    await _finish(tester);
  });
}
