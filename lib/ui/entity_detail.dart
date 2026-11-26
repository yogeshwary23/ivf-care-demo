import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../auth/roles.dart';
import '../data/entities.dart';
import '../data/schema.dart';
import 'entity_form.dart';
import 'entity_list.dart';
import 'extras.dart';
import 'theme.dart';
import 'widgets.dart';

class EntityDetailScreen extends StatelessWidget {
  final String entityKey;
  final String id;
  const EntityDetailScreen({super.key, required this.entityKey, required this.id});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final repo = app.repo;
    final def = entity(entityKey);
    Rec? r;
    String? error;
    try {
      r = repo.get(entityKey, id);
    } catch (e) {
      error = '$e';
    }
    final canEdit = app.can(entityKey, Act.edit) && entityKey != 'patients';
    final canDelete = app.can(entityKey, Act.delete) && entityKey != 'patients';
    final statusF = def.statusField == null ? null : def.field(def.statusField!);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('${def.singular} · $id'),
      ),
      body: PageBackground(
        child: r == null
            ? Center(child: EmptyState(error ?? '$id was not found (it may have been deleted).'))
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1100),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        _hero(context, def, r, canEdit, canDelete, statusF),
                        const SizedBox(height: 16),
                        if (detailExtras.containsKey(entityKey)) ...[
                          Entrance(child: detailExtras[entityKey]!(context, r)),
                          const SizedBox(height: 16),
                        ],
                        for (final s in def.sections) Entrance(index: 1, child: _section(context, def, r, s)),
                        _related(context, def, r),
                      ]),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _hero(BuildContext context, EntityDef def, Rec r, bool canEdit, bool canDelete, FieldDef? statusF) {
    final repo = AppScope.read(context).repo;
    return GlassCard(
      gradient: AppColors.heroGradient,
      padding: const EdgeInsets.all(22),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 14,
        spacing: 14,
        children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white.withOpacity(.12), borderRadius: BorderRadius.circular(16)),
              child: Icon(iconFor(def.icon), color: AppColors.gold, size: 28),
            ),
            const SizedBox(width: 14),
            Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Text(repo.title(def.key, r),
                    style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 4),
              Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text('${r['id']}', style: TextStyle(color: Colors.white.withOpacity(.75), fontSize: 13)),
                if (r['_demo'] == true) const DemoBadge() else const DemoBadge(text: 'USER-ENTERED DEMO'),
                if (def.statusField != null) StatusChip('${r[def.statusField] ?? ''}', dense: true),
              ]),
            ])),
          ]),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (canEdit && statusF != null && !statusF.readOnly)
              PopupMenuButton<String>(
                tooltip: 'Change ${statusF.label}',
                onSelected: (v) async {
                  try {
                    await repo.updateField(def.key, id, statusF.key, v);
                    if (context.mounted) showMessage(context, '${statusF.label} changed to $v');
                  } catch (e) {
                    if (context.mounted) showMessage(context, '$e', error: true);
                  }
                },
                itemBuilder: (_) => [for (final o in statusF.options) PopupMenuItem(value: o, child: Text(o))],
                child: _heroBtn(Icons.swap_horiz, 'Change ${statusF.label.toLowerCase()}'),
              ),
            if (canEdit)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () async {
                  final saved = await Navigator.of(context)
                      .push<Rec>(fadeRoute(EntityFormScreen(entityKey: def.key, existing: r)));
                  if (saved != null && context.mounted) showMessage(context, '${saved['id']} updated');
                },
                child: _heroBtn(Icons.edit_outlined, 'Edit'),
              ),
            if (canDelete)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () async {
                  final ok = await deleteRecord(context, def.key, id);
                  if (ok && context.mounted) Navigator.of(context).pop();
                },
                child: _heroBtn(Icons.delete_outline, 'Delete', danger: true),
              ),
            if (def.key == 'patients')
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => Navigator.of(context)
                    .push(fadeRoute(EntityDetailScreen(entityKey: 'couples', id: '${r['coupleId']}'))),
                child: _heroBtn(Icons.people_alt_outlined, 'Open couple file'),
              ),
          ]),
        ],
      ),
    );
  }

  Widget _heroBtn(IconData i, String t, {bool danger = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: danger ? AppColors.danger.withOpacity(.85) : Colors.white.withOpacity(.14),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(.2)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(i, color: Colors.white, size: 17),
          const SizedBox(width: 6),
          Text(t, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
        ]),
      );

  Widget _section(BuildContext context, EntityDef def, Rec r, String s) {
    final repo = AppScope.read(context).repo;
    final fields = def.fields.where((f) => f.section == s).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionTitle(s),
          LayoutBuilder(builder: (context, c) {
            final cols = c.maxWidth > 820 ? 3 : (c.maxWidth > 520 ? 2 : 1);
            final w = (c.maxWidth - 16 * (cols - 1)) / cols;
            return Wrap(spacing: 16, runSpacing: 14, children: [
              for (final f in fields)
                SizedBox(
                  width: f.type == FieldType.multiline ? c.maxWidth : w,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(f.label, style: const TextStyle(fontSize: 11.5, color: AppColors.muted, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 3),
                    _value(context, f, r[f.key], repo.display(f, r[f.key])),
                    if (f.key.endsWith('Dob') || f.key == 'dob')
                      Text('Age: ${ageFromDob(r[f.key] as String?) ?? '—'} years',
                          style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ]),
                ),
            ]);
          }),
        ]),
      ),
    );
  }

  Widget _value(BuildContext context, FieldDef f, dynamic raw, String shown) {
    if (f.type == FieldType.date) return Text(fmtDate(raw), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600));
    if (f.type == FieldType.ref && raw != null && '$raw'.isNotEmpty) {
      final app = AppScope.read(context);
      final canOpen = app.can(f.refEntity!, Act.view);
      return InkWell(
        onTap: canOpen
            ? () => Navigator.of(context).push(fadeRoute(EntityDetailScreen(entityKey: f.refEntity!, id: '$raw')))
            : null,
        child: Text(shown,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: canOpen ? AppColors.plum : AppColors.ink,
                decoration: canOpen ? TextDecoration.underline : null)),
      );
    }
    return Text(shown, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600));
  }

  /// Generic relationship viewer: every record (in modules the user can see)
  /// that references this record.
  Widget _related(BuildContext context, EntityDef def, Rec r) {
    final app = AppScope.read(context);
    final repo = app.repo;
    final groups = <(EntityDef, List<Rec>)>[];
    for (final e in allEntities) {
      if (e.key == 'patients' || !app.can(e.key, Act.view)) continue;
      final refs = e.fields.where((f) => f.type == FieldType.ref && f.refEntity == def.key).toList();
      if (refs.isEmpty) continue;
      final rows = repo.list(e.key).where((x) => refs.any((f) => x[f.key] == r['id']) && x['id'] != r['id']).toList();
      if (def.key == 'staff' && rows.length > 12) rows.removeRange(12, rows.length);
      if (rows.isNotEmpty) groups.add((e, rows));
    }
    if (def.key == 'couples' && app.can('patients', Act.view)) {
      groups.insert(0, (entity('patients'), repo.where('patients', 'coupleId', r['id'])));
    }
    if (groups.isEmpty) return const SizedBox.shrink();
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SectionTitle('Linked records'),
        for (final g in groups) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 6),
            child: Row(children: [
              Icon(iconFor(g.$1.icon), size: 16, color: AppColors.lavender),
              const SizedBox(width: 6),
              Text('${g.$1.title} (${g.$2.length})', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            ]),
          ),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final x in g.$2)
              ActionChip(
                backgroundColor: Colors.white,
                side: BorderSide(color: AppColors.status('${x[g.$1.statusField] ?? ''}').withOpacity(.4)),
                avatar: Icon(iconFor(g.$1.icon), size: 15, color: AppColors.plum),
                label: Text(
                  '${x['id']} · ${repo.title(g.$1.key, x)}${g.$1.statusField != null && g.$1.statusField != g.$1.titleField ? ' · ${x[g.$1.statusField] ?? ''}' : ''}',
                  style: const TextStyle(fontSize: 12),
                ),
                onPressed: () => Navigator.of(context)
                    .push(fadeRoute(EntityDetailScreen(entityKey: g.$1.key, id: '${x['id']}'))),
              ),
          ]),
        ],
      ]),
    );
  }
}
