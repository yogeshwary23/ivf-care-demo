// IVF CARE (DEMO) – repository / service layer.
// * Local persistence through a KeyValueStore (SharedPreferences in the app).
// * Safe initialisation: seed data is written ONLY for tables that do not yet
//   exist. Nothing is ever wiped; unreadable data is preserved under a backup key.
// * Every read/write is permission-checked here (not just hidden in the UI).
import 'dart:convert';

import '../auth/roles.dart';
import 'entities.dart';
import 'schema.dart';
import 'seed.dart';
import 'store.dart';

class RepoError implements Exception {
  final String message;
  RepoError(this.message);
  @override
  String toString() => message;
}

class ValidationFailed implements Exception {
  final Map<String, String> errors;
  ValidationFailed(this.errors);
  @override
  String toString() => errors.values.join('\n');
}

class Repository {
  static const prefix = 'ivfcare.v1.';
  final KeyValueStore store;
  final DateTime Function() clock;
  final Map<String, List<Rec>> _t = {};
  List<Rec> _activity = [];
  DemoAccount? _user;
  final List<void Function()> _listeners = [];
  bool seededThisRun = false;

  Repository(this.store, {DateTime Function()? clock}) : clock = clock ?? DateTime.now;

  // ───────────── listeners ─────────────
  void addListener(void Function() l) => _listeners.add(l);
  void removeListener(void Function() l) => _listeners.remove(l);
  void _notify() {
    for (final l in List.of(_listeners)) {
      l();
    }
  }

  // ───────────── init / persistence ─────────────
  Future<void> init() async {
    SeedData? seed;
    SeedData getSeed() => seed ??= buildSeed(clock());
    for (final e in allEntities) {
      if (e.key == 'patients') continue;
      final raw = store.getString('$prefix${e.key}');
      List<Rec>? rows;
      if (raw != null) {
        try {
          rows = (jsonDecode(raw) as List).map((x) => Map<String, dynamic>.from(x as Map)).toList();
        } catch (_) {
          // Never destroy data: keep the unreadable copy for inspection.
          await store.setString('$prefix${e.key}.backup', raw);
          rows = null;
        }
      }
      if (rows == null) {
        rows = getSeed().tables[e.key]!.map((r) => Map<String, dynamic>.from(r)).toList();
        await store.setString('$prefix${e.key}', jsonEncode(rows));
        seededThisRun = true;
      }
      _t[e.key] = rows;
    }
    final act = store.getString('${prefix}activity');
    if (act == null) {
      _activity = getSeed().activity;
      await store.setString('${prefix}activity', jsonEncode(_activity));
    } else {
      try {
        _activity = (jsonDecode(act) as List).map((x) => Map<String, dynamic>.from(x as Map)).toList();
      } catch (_) {
        _activity = [];
      }
    }
    if (store.getString('${prefix}seededAt') == null) {
      await store.setString('${prefix}seededAt', clock().toIso8601String());
    }
  }

  Future<void> _persist(String key) => store.setString('$prefix$key', jsonEncode(_t[key]));

  // ───────────── session ─────────────
  DemoAccount? get user => _user;
  Role? get role => _user?.role;
  void setUser(DemoAccount? a) {
    _user = a;
    _notify();
  }

  bool can(String entityKey, Act act) => _user != null && canRole(_user!.role, entityKey, act);
  static bool canRole(Role r, String entityKey, Act act) => can_(r, entityKey, act);

  void _require(String entityKey, Act act) {
    if (_user == null) throw PermissionDenied('Please log in first.');
    if (!can(entityKey, act)) {
      throw PermissionDenied(
          '${_user!.role.label} is not permitted to ${act.name} ${entity(entityKey).title}.');
    }
  }

  bool _inScope(String entityKey, Rec r) {
    if (_user == null || !isScopedToCouple(_user!.role)) return true;
    final cid = _user!.coupleId;
    if (entityKey == 'couples') return r['id'] == cid;
    final cf = entity(entityKey).coupleField;
    if (cf == null) return false;
    return r[cf] == cid;
  }

  // ───────────── reads ─────────────
  List<Rec> _raw(String key) => key == 'patients' ? _derivePatients() : (_t[key] ?? const []);

  List<Rec> list(String entityKey) {
    _require(entityKey, Act.view);
    return _raw(entityKey).where((r) => _inScope(entityKey, r)).map((r) => Map<String, dynamic>.from(r)).toList();
  }

  List<Rec> listOrEmpty(String entityKey) => can(entityKey, Act.view) ? list(entityKey) : <Rec>[];

  Rec? get(String entityKey, String? id) {
    if (id == null) return null;
    _require(entityKey, Act.view);
    for (final r in _raw(entityKey)) {
      if (r['id'] == id) {
        if (!_inScope(entityKey, r)) throw PermissionDenied('This record belongs to another couple.');
        return Map<String, dynamic>.from(r);
      }
    }
    return null;
  }

  List<Rec> where(String entityKey, String field, dynamic value) =>
      listOrEmpty(entityKey).where((r) => r[field] == value).toList();

  List<Rec> get activity => List.unmodifiable(_activity);

  List<Rec> _derivePatients() {
    final out = <Rec>[];
    for (final c in _t['couples'] ?? const <Rec>[]) {
      out.add({
        'id': c['femalePatientId'], 'name': c['femaleName'], 'gender': 'Female', 'coupleId': c['id'],
        'dob': c['femaleDob'], 'age': ageFromDob(c['femaleDob'] as String?, clock()), 'phone': c['femalePhone'],
        'blood': c['femaleBlood'], 'medical': c['femaleMedical'],
        'history': 'Menstrual: ${c['femaleMenstrual'] ?? '-'}\nPregnancy: ${c['femalePregnancy'] ?? '-'}\n'
            'Previous IVF: ${c['femaleIvf'] ?? '-'}',
        '_demo': c['_demo'],
      });
      out.add({
        'id': c['malePatientId'], 'name': c['maleName'], 'gender': 'Male', 'coupleId': c['id'],
        'dob': c['maleDob'], 'age': ageFromDob(c['maleDob'] as String?, clock()), 'phone': c['malePhone'],
        'blood': c['maleBlood'], 'medical': c['maleMedical'], 'history': 'Semen analysis: ${c['maleSemen'] ?? '-'}',
        '_demo': c['_demo'],
      });
    }
    return out;
  }

  // ───────────── display helpers (no permission needed: titles only) ─────────────
  String title(String entityKey, Rec? r) {
    if (r == null) return '—';
    if (entityKey == 'couples') {
      final f = '${r['femaleName'] ?? ''}'.split(' ');
      final m = '${r['maleName'] ?? ''}'.split(' ');
      return '${f.first} & ${m.first} ${f.length > 1 ? f.last : ''}'.trim();
    }
    final def = entity(entityKey);
    final v = r[def.titleField];
    if (v == null || '$v'.isEmpty) return '${r['id']}';
    final f = def.field(def.titleField);
    if (f != null && f.type == FieldType.ref) return refTitle(f.refEntity!, '$v');
    return '$v';
  }

  String refTitle(String entityKey, String? id) {
    if (id == null || id.isEmpty) return '—';
    for (final r in _raw(entityKey)) {
      if (r['id'] == id) {
        return entityKey == 'couples' || entityKey == 'staff' || entityKey == 'packages'
            ? title(entityKey, r)
            : '$id · ${title(entityKey, r)}';
      }
    }
    return id;
  }

  String display(FieldDef f, dynamic v) {
    if (v == null || '$v'.isEmpty) return '—';
    if (f.type == FieldType.ref) return refTitle(f.refEntity!, '$v');
    if (f.unit == '₹') return inr(v);
    if (f.unit != null) return '$v ${f.unit}';
    if (f.type == FieldType.decimal && v is num) return v.toStringAsFixed(v % 1 == 0 ? 0 : 1);
    return '$v';
  }

  /// Options for a ref field (respecting refWhere and the user's scope).
  List<Rec> refOptions(FieldDef f) {
    final key = f.refEntity!;
    final rows = can(key, Act.view) ? list(key) : <Rec>[];
    return rows.where((r) {
      for (final e in f.refWhere.entries) {
        if (!e.value.contains(r[e.key])) return false;
      }
      return true;
    }).toList();
  }

  // ───────────── writes ─────────────
  String nextId(String entityKey) {
    final def = entity(entityKey);
    var max = 0;
    for (final r in _raw(entityKey)) {
      final n = int.tryParse('${r['id']}'.split('-').last) ?? 0;
      if (n > max) max = n;
    }
    return '${def.idPrefix}-${(max + 1).toString().padLeft(4, '0')}';
  }

  Map<String, String> validate(String entityKey, Rec data) {
    final def = entity(entityKey);
    final errors = <String, String>{};
    for (final f in def.fields) {
      if (f.readOnly) continue;
      final err = validateField(f, data[f.key]);
      if (err != null) {
        errors[f.key] = err;
        continue;
      }
      final v = data[f.key];
      if (f.type == FieldType.ref && v != null && '$v'.isNotEmpty) {
        if (!_raw(f.refEntity!).any((r) => r['id'] == v)) errors[f.key] = '${f.label}: $v does not exist';
        if (f.refEntity == entityKey && v == data['id']) errors[f.key] = 'A record cannot reference itself';
      }
    }
    // Cross-field sanity checks (data-entry consistency only – not clinical logic).
    if (entityKey == 'opu') {
      final ret = _int(data['retrieved']), mat = _int(data['mature']), imm = _int(data['immature']);
      if (ret != null && mat != null && mat > ret) errors['mature'] = 'Mature oocytes cannot exceed retrieved';
      if (ret != null && mat != null && imm != null && mat + imm > ret) {
        errors['immature'] = 'Mature + immature cannot exceed retrieved';
      }
    }
    if (entityKey == 'invoices') {
      final pre = Map<String, dynamic>.from(data);
      pre['total'] = computeInvoiceTotal(pre);
      if ((_int(pre['paid']) ?? 0) > (pre['total'] as int)) errors['paid'] = 'Paid amount exceeds the net total';
    }
    return errors;
  }

  static int? _int(dynamic v) => v is num ? v.round() : int.tryParse('${v ?? ''}');

  /// Create (no id / unknown id) or update. Returns the saved record.
  Future<Rec> save(String entityKey, Rec input) async {
    if (entityKey == 'patients') throw RepoError('Patient profiles are edited through the couple record.');
    final def = entity(entityKey);
    final rows = _t[entityKey]!;
    final idx = input['id'] == null ? -1 : rows.indexWhere((r) => r['id'] == input['id']);
    final creating = idx < 0;
    _require(entityKey, creating ? Act.create : Act.edit);

    final data = <String, dynamic>{};
    for (final f in def.fields) {
      var v = input[f.key];
      if (v is String) v = v.trim();
      if (v == '') v = null;
      if (v != null && f.type == FieldType.integer) v = int.tryParse('$v') ?? v;
      if (v != null && f.type == FieldType.decimal) v = double.tryParse('$v') ?? v;
      data[f.key] = v;
    }
    data['id'] = creating ? nextId(entityKey) : input['id'];

    if (!creating) {
      final existing = rows[idx];
      if (!_inScope(entityKey, existing)) throw PermissionDenied('This record belongs to another couple.');
      // keep server-side/readonly values
      for (final f in def.fields.where((f) => f.readOnly)) {
        data[f.key] = existing[f.key];
      }
      data['_demo'] = existing['_demo'];
    }

    // computed fields
    if (entityKey == 'couples' && creating) {
      var max = 1000;
      for (final c in rows) {
        final n = int.tryParse('${c['femalePatientId'] ?? ''}'.replaceAll(RegExp(r'\D'), '')) ?? 0;
        if (n > max) max = n;
      }
      data['femalePatientId'] = 'PF-${max + 1}';
      data['malePatientId'] = 'PM-${max + 1}';
    }
    if (entityKey == 'invoices') {
      data['total'] = computeInvoiceTotal(data);
      data['paid'] ??= 0;
      data['status'] = invoiceStatus(data);
    }

    final errors = validate(entityKey, data);
    if (errors.isNotEmpty) throw ValidationFailed(errors);
    if (!_inScope(entityKey, data)) throw PermissionDenied('You can only manage your own couple records.');

    if (creating) {
      rows.add(data);
    } else {
      rows[idx] = data;
    }
    await _persist(entityKey);
    await _log('${creating ? 'Created' : 'Updated'} ${def.singular} ${data['id']}', def.icon);
    _notify();
    return Map<String, dynamic>.from(data);
  }

  Future<Rec> updateField(String entityKey, String id, String field, dynamic value) async {
    final r = get(entityKey, id);
    if (r == null) throw RepoError('$id not found');
    r[field] = value;
    return save(entityKey, r);
  }

  /// Records in other tables that reference [id] (used to block unsafe deletes).
  Map<String, int> dependents(String entityKey, String id) {
    final out = <String, int>{};
    for (final e in allEntities) {
      if (e.key == 'patients' || !_t.containsKey(e.key)) continue;
      final refFields = e.fields.where((f) => f.type == FieldType.ref && f.refEntity == entityKey).toList();
      if (refFields.isEmpty) continue;
      final n = _t[e.key]!.where((r) => refFields.any((f) => r[f.key] == id) && r['id'] != id).length;
      if (n > 0) out[e.title] = n;
    }
    return out;
  }

  Future<void> delete(String entityKey, String id) async {
    if (entityKey == 'patients') throw RepoError('Patient profiles are removed through the couple record.');
    _require(entityKey, Act.delete);
    final rows = _t[entityKey]!;
    final idx = rows.indexWhere((r) => r['id'] == id);
    if (idx < 0) throw RepoError('$id not found');
    if (!_inScope(entityKey, rows[idx])) throw PermissionDenied('This record belongs to another couple.');
    final deps = dependents(entityKey, id);
    if (deps.isNotEmpty) {
      throw RepoError('Cannot delete $id – it is linked to: '
          '${deps.entries.map((e) => '${e.value} ${e.key}').join(', ')}. Remove or re-link those first.');
    }
    rows.removeAt(idx);
    await _persist(entityKey);
    await _log('Deleted ${entity(entityKey).singular} $id', entity(entityKey).icon);
    _notify();
  }

  Future<void> _log(String text, String icon) async {
    final now = clock();
    final who = _user?.username ?? 'system';
    _activity.insert(0, {'at': now.toIso8601String().substring(0, 16), 'text': '$text (by $who)', 'icon': icon});
    if (_activity.length > 60) _activity = _activity.sublist(0, 60);
    await store.setString('${prefix}activity', jsonEncode(_activity));
  }

  /// All records of a couple, across modules, ordered by date (patient timeline).
  List<({String entityKey, Rec rec, String date})> coupleTimeline(String coupleId) {
    final out = <({String entityKey, Rec rec, String date})>[];
    for (final e in allEntities) {
      if (e.coupleField == null || e.key == 'patients' || !can(e.key, Act.view)) continue;
      for (final r in list(e.key)) {
        if (r[e.coupleField] != coupleId) continue;
        final date = e.dateField == null ? null : r[e.dateField] as String?;
        if (date == null) continue;
        out.add((entityKey: e.key, rec: r, date: date));
      }
    }
    out.sort((a, b) => b.date.compareTo(a.date));
    return out;
  }
}

// Avoid a name clash between Repository.can (instance) and roles.can (top level).
bool can_(Role r, String entityKey, Act act) => can(r, entityKey, act);

String inr(dynamic v) {
  final n = v is num ? v.round() : int.tryParse('$v') ?? 0;
  final s = n.abs().toString();
  String out;
  if (s.length <= 3) {
    out = s;
  } else {
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    out = '${parts.join(',')},$last3';
  }
  return '${n < 0 ? '-' : ''}₹$out';
}
