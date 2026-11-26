// Pure-Dart self test of the data layer (no Flutter needed).
// Run:  dart run tool/selftest.dart
import 'dart:convert';

import 'package:ivf_care/auth/auth_service.dart';
import 'package:ivf_care/auth/roles.dart';
import 'package:ivf_care/data/entities.dart';
import 'package:ivf_care/data/repository.dart';
import 'package:ivf_care/data/schema.dart';
import 'package:ivf_care/data/store.dart';

var _pass = 0, _fail = 0;
void check(bool cond, String name) {
  if (cond) {
    _pass++;
  } else {
    _fail++;
    print('FAIL: $name');
  }
}

Future<void> expectThrows<T>(Future<void> Function() f, String name) async {
  try {
    await f();
    check(false, '$name (no exception)');
  } catch (e) {
    check(e is T, '$name (got ${e.runtimeType}: $e)');
  }
}

Future<void> main() => runSelfTest();

Future<void> runSelfTest() async {
  final store = MemoryStore();
  final fixed = DateTime(2026, 11, 26, 10);
  final repo = Repository(store, clock: () => fixed);
  await repo.init();
  final auth = AuthService(repo);

  // ── seed counts ──
  check(await auth.login('admin', 'Admin@123') == null, 'admin login');
  final expected = {
    'couples': 30, 'patients': 60, 'cycles': 20, 'opu': 15, 'oocytes': 30, 'fertilization': 25,
    'embryos': 40, 'transfers': 12, 'cryobank': 20, 'pregnancy': 15, 'appointments': 40, 'invoices': 30,
    'enquiries': 24,
  };
  expected.forEach((k, n) => check(repo.list(k).length == n, 'seed $k = $n (got ${repo.list(k).length})'));
  final staff = repo.list('staff');
  check(staff.where((s) => s['role'] == 'IVF Consultant').length == 8, '8 doctors');
  check(staff.where((s) => ['Embryologist', 'Andrologist', 'Lab Technician'].contains(s['role'])).length == 6,
      '6 embryology/lab staff');
  final today = isoDate(fixed);
  check(repo.list('appointments').where((a) => a['date'] == today).length == 16, '16 appointments today');
  check(repo.list('couples').every((c) => c['_demo'] == true), 'all seed rows flagged DEMO');

  // ── every seeded record passes validation & refs resolve ──
  for (final e in allEntities) {
    if (e.key == 'patients') continue;
    for (final r in repo.list(e.key)) {
      final errs = repo.validate(e.key, r);
      check(errs.isEmpty, 'seed valid ${e.key} ${r['id']}: $errs');
    }
  }

  // ── deterministic seed ──
  final store2 = MemoryStore();
  final repo2 = Repository(store2, clock: () => fixed);
  await repo2.init();
  for (final e in allEntities.where((e) => e.key != 'patients')) {
    check(store.data['${Repository.prefix}${e.key}'] == store2.data['${Repository.prefix}${e.key}'],
        'deterministic ${e.key}');
  }

  // ── CRUD + validation ──
  final c = await repo.save('couples', {
    'femaleName': 'Test Female', 'femaleDob': '1992-01-05', 'femalePhone': '9876543210',
    'maleName': 'Test Male', 'maleDob': '1990-02-02', 'malePhone': '9876543211',
    'regDate': today, 'doctorId': 'STF-0001', 'treatmentStatus': 'Registered',
  });
  check(c['id'] == 'CPL-0031', 'couple id generated (${c['id']})');
  check(c['femalePatientId'] == 'PF-1031' && c['malePatientId'] == 'PM-1031', 'patient ids generated');
  check(repo.list('patients').length == 62, 'patients derived after add');
  await expectThrows<ValidationFailed>(
      () => repo.save('couples', {'femaleName': 'x'}), 'required-field validation');
  await expectThrows<ValidationFailed>(
      () => repo.save('opu', {'coupleId': 'CPL-0001', 'cycleId': 'CYC-0001', 'doctorId': 'STF-0001',
            'date': today, 'retrieved': 5, 'mature': 9, 'status': 'Completed'}), 'OPU mature>retrieved rejected');
  await expectThrows<ValidationFailed>(
      () => repo.save('appointments', {'coupleId': 'CPL-9999', 'doctorId': 'STF-0001', 'date': today,
            'time': '10:00', 'type': 'Follow-up', 'status': 'Scheduled'}), 'bad reference rejected');
  final upd = await repo.updateField('couples', 'CPL-0031', 'treatmentStatus', 'Under Evaluation');
  check(upd['treatmentStatus'] == 'Under Evaluation' && upd['femalePatientId'] == 'PF-1031', 'status change keeps ids');
  await expectThrows<RepoError>(() => repo.delete('couples', 'CPL-0001'), 'delete blocked by linked records');
  await repo.delete('couples', 'CPL-0031');
  check(repo.get('couples', 'CPL-0031') == null, 'delete works');

  // invoice computation
  final inv = await repo.save('invoices', {'coupleId': 'CPL-0002', 'date': today, 'packageAmt': 100000,
    'consultAmt': 1500, 'discount': 1500, 'paid': 40000});
  check(inv['total'] == 100000 && inv['status'] == 'Partially Paid', 'invoice total/status');
  check(inr(1850000) == '₹18,50,000', 'INR format (${inr(1850000)})');

  // ── persistence: new repository over same store sees changes, seed not re-applied ──
  final repo3 = Repository(store, clock: () => fixed.add(const Duration(days: 3)));
  await repo3.init();
  check(!repo3.seededThisRun, 'no re-seed on restart');
  repo3.setUser(demoAccounts.first);
  check(repo3.list('invoices').any((r) => r['id'] == inv['id']), 'invoice persisted');
  check(repo3.get('couples', 'CPL-0031') == null, 'deletion persisted');

  // corrupt table is preserved, not destroyed
  store.data['${Repository.prefix}packages'] = '{broken';
  final repo4 = Repository(store, clock: () => fixed);
  await repo4.init();
  check(store.data['${Repository.prefix}packages.backup'] == '{broken', 'corrupt data backed up');

  // ── all demo credentials + role permissions ──
  for (final a in demoAccounts) {
    check(await auth.login(a.username, a.password) == null, 'login ${a.username}');
    check(repo.role == a.role, 'role ${a.username}');
  }
  check(await auth.login('admin', 'wrong-pass') != null, 'wrong password rejected');
  check(await auth.login('admin@x.com', 'Admin@123') != null, 'email login rejected');
  check(await auth.login('', '') != null, 'empty rejected');

  await auth.login('accounts', 'Accounts@123');
  await expectThrows<PermissionDenied>(() async => repo.list('embryos'), 'accountant cannot view embryos');
  await expectThrows<PermissionDenied>(() => repo.delete('couples', 'CPL-0030'), 'accountant cannot delete couple');

  await auth.login('embryo', 'Embryo@123');
  await expectThrows<PermissionDenied>(() async => repo.list('invoices'), 'embryologist cannot view billing');
  final emb = await repo.updateField('embryos', 'EMB-0002', 'grade', '4AB');
  check(emb['grade'] == '4AB', 'embryologist grades embryo');

  await auth.login('reception', 'Reception@123');
  await expectThrows<PermissionDenied>(
      () => repo.updateField('embryos', 'EMB-0002', 'grade', '3BB'), 'receptionist cannot edit embryo');

  await auth.login('patient', 'Patient@123', remember: true);
  check(repo.list('couples').length == 1 && repo.list('couples').first['id'] == 'CPL-0001', 'patient sees own couple');
  check(repo.list('appointments').every((a) => a['coupleId'] == 'CPL-0001'), 'patient appointments scoped');
  check(repo.list('appointments').isNotEmpty, 'patient has appointments');
  await expectThrows<PermissionDenied>(() async => repo.get('couples', 'CPL-0002'), 'patient blocked from others');
  await expectThrows<PermissionDenied>(() => repo.updateField('couples', 'CPL-0001', 'city', 'Pune'),
      'patient read-only');

  // remember me
  final repo5 = Repository(store, clock: () => fixed);
  await repo5.init();
  check(AuthService(repo5).restore() && repo5.role == Role.patient, 'remember-me restores session');
  await AuthService(repo5).logout();
  check(!AuthService(repo5).restore(), 'logout clears session');
  check(!store.data.values.any((v) => v.contains('Patient@123')), 'password never persisted');

  // timeline
  await auth.login('doctor', 'Doctor@123');
  final tl = repo.coupleTimeline('CPL-0001');
  check(tl.length > 10, 'couple timeline has entries (${tl.length})');

  print(const JsonEncoder().convert({'passed': _pass, 'failed': _fail}));
  if (_fail > 0) throw Exception('$_fail checks failed');
}
