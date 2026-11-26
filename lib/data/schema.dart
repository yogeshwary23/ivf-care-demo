// IVF CARE – Fertility & Embryology Management ERP (DEMO)
// Entity / field schema definitions. Pure Dart (no Flutter imports) so the
// data layer can be unit-tested with the plain Dart SDK.
//
// Domain vocabulary (stages, grades, statuses) is modelled on the AURA IVF /
// thrumble.fertility clinical workflow (MIT licensed – see THIRD_PARTY_NOTICES.md).

enum FieldType { text, multiline, integer, decimal, date, time, dropdown, ref }

class FieldDef {
  final String key;
  final String label;
  final FieldType type;
  final bool required;
  final List<String> options;
  final String? refEntity;

  /// Optional filter applied to referenced records: field -> allowed values.
  final Map<String, List<String>> refWhere;
  final bool inList;
  final bool readOnly;
  final String section;
  final num? min;
  final num? max;
  final String? unit;
  final String? hint;

  const FieldDef(
    this.key,
    this.label, {
    this.type = FieldType.text,
    this.required = false,
    this.options = const [],
    this.refEntity,
    this.refWhere = const {},
    this.inList = false,
    this.readOnly = false,
    this.section = 'Details',
    this.min,
    this.max,
    this.unit,
    this.hint,
  });

  bool get isNumeric => type == FieldType.integer || type == FieldType.decimal;
}

class EntityDef {
  final String key;
  final String title;
  final String singular;
  final String icon; // resolved to IconData in the UI layer
  final String idPrefix;
  final List<FieldDef> fields;
  final String titleField;
  final String? subtitleField;
  final String? statusField;
  final String? dateField;

  /// Field holding the couple reference (used for patient scoping & timelines).
  final String? coupleField;
  final String group;
  final String description;

  const EntityDef({
    required this.key,
    required this.title,
    required this.singular,
    required this.icon,
    required this.idPrefix,
    required this.fields,
    required this.titleField,
    this.subtitleField,
    this.statusField,
    this.dateField,
    this.coupleField = 'coupleId',
    required this.group,
    this.description = '',
  });

  FieldDef? field(String key) {
    for (final f in fields) {
      if (f.key == key) return f;
    }
    return null;
  }

  List<FieldDef> get listFields => fields.where((f) => f.inList).toList();

  List<String> get statusOptions =>
      statusField == null ? const [] : (field(statusField!)?.options ?? const []);

  List<String> get sections {
    final out = <String>[];
    for (final f in fields) {
      if (!out.contains(f.section)) out.add(f.section);
    }
    return out;
  }
}

/// A stored record. Values are JSON-compatible (String / num / null).
typedef Rec = Map<String, dynamic>;

/// Validation shared by the form UI and the repository (so invalid data can
/// never be saved even if the UI is bypassed).
String? validateField(FieldDef f, dynamic value) {
  final s = value == null ? '' : value.toString().trim();
  if (s.isEmpty) {
    return f.required ? '${f.label} is required' : null;
  }
  switch (f.type) {
    case FieldType.integer:
      final v = int.tryParse(s);
      if (v == null) return '${f.label} must be a whole number';
      if (f.min != null && v < f.min!) return '${f.label} must be ≥ ${f.min}';
      if (f.max != null && v > f.max!) return '${f.label} must be ≤ ${f.max}';
      break;
    case FieldType.decimal:
      final v = double.tryParse(s);
      if (v == null) return '${f.label} must be a number';
      if (f.min != null && v < f.min!) return '${f.label} must be ≥ ${f.min}';
      if (f.max != null && v > f.max!) return '${f.label} must be ≤ ${f.max}';
      break;
    case FieldType.date:
      if (DateTime.tryParse(s) == null) return '${f.label} must be a date (YYYY-MM-DD)';
      break;
    case FieldType.time:
      if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(s)) {
        return '${f.label} must be HH:MM';
      }
      break;
    case FieldType.dropdown:
      if (f.options.isNotEmpty && !f.options.contains(s)) {
        return '${f.label}: "$s" is not a valid option';
      }
      break;
    default:
      if (f.key.toLowerCase().contains('phone') &&
          !RegExp(r'^[+]?[0-9 ]{10,14}$').hasMatch(s)) {
        return 'Enter a valid 10-digit contact number';
      }
  }
  return null;
}

String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

int? ageFromDob(String? dob, [DateTime? now]) {
  final d = dob == null ? null : DateTime.tryParse(dob);
  if (d == null) return null;
  final n = now ?? DateTime.now();
  var a = n.year - d.year;
  if (n.month < d.month || (n.month == d.month && n.day < d.day)) a--;
  return a;
}
