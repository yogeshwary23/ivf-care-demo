import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../auth/roles.dart';
import '../data/entities.dart';
import '../data/repository.dart';
import '../data/schema.dart';
import 'theme.dart';
import 'widgets.dart';

/// Generic add / edit form with validation for any entity.
class EntityFormScreen extends StatefulWidget {
  final String entityKey;
  final Rec? existing;
  final Rec? prefill;
  const EntityFormScreen({super.key, required this.entityKey, this.existing, this.prefill});
  @override
  State<EntityFormScreen> createState() => _EntityFormScreenState();
}

class _EntityFormScreenState extends State<EntityFormScreen> {
  final _form = GlobalKey<FormState>();
  final Map<String, TextEditingController> _ctl = {};
  final Map<String, String?> _drop = {};
  Map<String, String> _serverErrors = {};
  bool _saving = false;

  EntityDef get def => entity(widget.entityKey);
  bool get editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final src = <String, dynamic>{...?widget.prefill, ...?widget.existing};
    for (final f in def.fields) {
      final v = src[f.key];
      if (f.type == FieldType.dropdown || f.type == FieldType.ref) {
        _drop[f.key] = v == null || '$v'.isEmpty ? null : '$v';
      } else {
        _ctl[f.key] = TextEditingController(text: v == null ? '' : _fmtNum(v));
      }
    }
    // sensible defaults for new records
    if (!editing) {
      if (def.dateField != null && (_ctl[def.dateField]?.text.isEmpty ?? false) &&
          def.field(def.dateField!)!.required) {
        _ctl[def.dateField]!.text = isoDate(DateTime.now());
      }
      if (def.statusField != null && _drop[def.statusField] == null) {
        final f = def.field(def.statusField!)!;
        if (f.options.isNotEmpty && !f.readOnly) _drop[def.statusField!] = f.options.first;
      }
    }
  }

  static String _fmtNum(dynamic v) => v is double && v % 1 == 0 ? v.toStringAsFixed(0) : '$v';

  @override
  void dispose() {
    for (final c in _ctl.values) {
      c.dispose();
    }
    super.dispose();
  }

  Rec _collect() {
    final out = <String, dynamic>{...?widget.existing};
    for (final f in def.fields) {
      out[f.key] = _drop.containsKey(f.key) ? _drop[f.key] : _ctl[f.key]?.text;
    }
    return out;
  }

  Future<void> _save() async {
    setState(() => _serverErrors = {});
    if (!_form.currentState!.validate()) {
      showMessage(context, 'Please correct the highlighted fields', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final saved = await AppScope.read(context).repo.save(def.key, _collect());
      if (mounted) Navigator.of(context).pop(saved);
    } on ValidationFailed catch (e) {
      setState(() => _serverErrors = e.errors);
      _form.currentState!.validate();
      if (mounted) showMessage(context, 'Please correct the highlighted fields', error: true);
    } catch (e) {
      if (mounted) showMessage(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final allowed = app.can(def.key, editing ? Act.edit : Act.create);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(editing ? 'Edit ${def.singular} · ${widget.existing!['id']}' : 'New ${def.singular}'),
      ),
      extendBodyBehindAppBar: false,
      body: PageBackground(
        child: !allowed
            ? const Center(child: EmptyState('You do not have permission for this action.'))
            : Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 980),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          InfoBanner(
                            def.description.isNotEmpty
                                ? 'DEMO DATA ENTRY – ${def.description}'
                                : 'DEMO DATA ENTRY – enter fictional sample values only.',
                            icon: Icons.science_outlined,
                          ),
                          const SizedBox(height: 14),
                          for (final s in def.sections) _section(s),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
      ),
      bottomNavigationBar: !allowed
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                decoration: BoxDecoration(color: Colors.white, boxShadow: [
                  BoxShadow(color: AppColors.plum.withOpacity(.08), blurRadius: 20, offset: const Offset(0, -4)),
                ]),
                child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.check, size: 18),
                    label: Text(editing ? 'Save Changes' : 'Create ${def.singular}'),
                  ),
                ]),
              ),
            ),
    );
  }

  Widget _section(String name) {
    final fields = def.fields.where((f) => f.section == name).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionTitle(name),
          LayoutBuilder(builder: (context, c) {
            final cols = c.maxWidth > 640 ? 2 : 1;
            final w = (c.maxWidth - 14 * (cols - 1)) / cols;
            return Wrap(spacing: 14, runSpacing: 14, children: [
              for (final f in fields)
                SizedBox(width: f.type == FieldType.multiline ? c.maxWidth : w, child: _field(f)),
            ]);
          }),
        ]),
      ),
    );
  }

  String? _validator(FieldDef f, dynamic v) => _serverErrors[f.key] ?? validateField(f, v);

  InputDecoration _dec(FieldDef f) => InputDecoration(
        labelText: '${f.label}${f.required ? ' *' : ''}',
        suffixText: f.unit,
        helperText: f.hint,
      );

  Widget _field(FieldDef f) {
    final repo = AppScope.read(context).repo;
    if (f.readOnly) {
      final v = widget.existing?[f.key];
      return InputDecorator(
        decoration: _dec(f).copyWith(helperText: 'Generated automatically', enabled: false),
        child: Text(v == null ? 'Auto' : repo.display(f, v), style: const TextStyle(color: AppColors.muted)),
      );
    }
    switch (f.type) {
      case FieldType.dropdown:
      case FieldType.ref:
        final opts = <(String, String)>[];
        if (f.type == FieldType.dropdown) {
          for (final o in f.options) {
            opts.add((o, o));
          }
        } else {
          for (final r in repo.refOptions(f)) {
            if (r['id'] == widget.existing?['id'] && f.refEntity == def.key) continue;
            opts.add(('${r['id']}', '${r['id']} · ${repo.title(f.refEntity!, r)}'));
          }
        }
        final cur = _drop[f.key];
        if (cur != null && !opts.any((o) => o.$1 == cur)) {
          opts.insert(0, (cur, f.type == FieldType.ref ? repo.refTitle(f.refEntity!, cur) : cur));
        }
        return DropdownButtonFormField<String>(
          value: cur,
          isExpanded: true,
          decoration: _dec(f),
          items: [
            if (!f.required) const DropdownMenuItem<String>(value: null, child: Text('—', style: TextStyle(color: AppColors.muted))),
            for (final o in opts)
              DropdownMenuItem<String>(value: o.$1, child: Text(o.$2, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (v) => setState(() {
            _drop[f.key] = v;
            _serverErrors.remove(f.key);
          }),
          validator: (v) => _validator(f, v),
        );
      case FieldType.date:
        return TextFormField(
          controller: _ctl[f.key],
          readOnly: true,
          decoration: _dec(f).copyWith(suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18)),
          validator: (v) => _validator(f, v),
          onTap: () async {
            final init = DateTime.tryParse(_ctl[f.key]!.text) ?? DateTime.now();
            final d = await showDatePicker(
              context: context,
              initialDate: init,
              firstDate: DateTime(1950),
              lastDate: DateTime(2100),
            );
            if (d != null) setState(() => _ctl[f.key]!.text = isoDate(d));
          },
        );
      case FieldType.time:
        return TextFormField(
          controller: _ctl[f.key],
          readOnly: true,
          decoration: _dec(f).copyWith(suffixIcon: const Icon(Icons.schedule, size: 18)),
          validator: (v) => _validator(f, v),
          onTap: () async {
            final parts = _ctl[f.key]!.text.split(':');
            final init = parts.length == 2
                ? TimeOfDay(hour: int.tryParse(parts[0]) ?? 9, minute: int.tryParse(parts[1]) ?? 0)
                : const TimeOfDay(hour: 9, minute: 0);
            final t = await showTimePicker(context: context, initialTime: init);
            if (t != null) {
              setState(() => _ctl[f.key]!.text =
                  '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
            }
          },
        );
      case FieldType.integer:
      case FieldType.decimal:
        return TextFormField(
          controller: _ctl[f.key],
          keyboardType: TextInputType.numberWithOptions(decimal: f.type == FieldType.decimal),
          decoration: _dec(f),
          validator: (v) => _validator(f, v),
          onChanged: (_) => _serverErrors.remove(f.key),
        );
      case FieldType.multiline:
        return TextFormField(
          controller: _ctl[f.key],
          minLines: 2,
          maxLines: 5,
          decoration: _dec(f),
          validator: (v) => _validator(f, v),
        );
      case FieldType.text:
        return TextFormField(
          controller: _ctl[f.key],
          keyboardType: f.key.toLowerCase().contains('phone') ? TextInputType.phone : TextInputType.text,
          decoration: _dec(f),
          validator: (v) => _validator(f, v),
          onChanged: (_) => _serverErrors.remove(f.key),
        );
    }
  }
}
