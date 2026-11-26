import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../auth/roles.dart';
import '../data/entities.dart';
import '../data/schema.dart';
import 'entity_detail.dart';
import 'entity_form.dart';
import 'theme.dart';
import 'widgets.dart';

/// Generic searchable / filterable / sortable list for any entity.
class EntityListScreen extends StatefulWidget {
  final String entityKey;
  final List<Widget> headerActions;
  final Widget? top;
  final bool showHeader;
  final bool Function(Rec r)? where;
  const EntityListScreen({
    super.key,
    required this.entityKey,
    this.headerActions = const [],
    this.top,
    this.showHeader = true,
    this.where,
  });
  @override
  State<EntityListScreen> createState() => _EntityListScreenState();
}

class _EntityListScreenState extends State<EntityListScreen> {
  final _search = TextEditingController();
  String _query = '';
  String? _status;
  String? _sortField;
  bool _asc = false;
  int _limit = 30;

  EntityDef get def => entity(widget.entityKey);

  @override
  void didUpdateWidget(covariant EntityListScreen old) {
    super.didUpdateWidget(old);
    if (old.entityKey != widget.entityKey) {
      _search.clear();
      _query = '';
      _status = null;
      _sortField = null;
      _limit = 30;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final repo = app.repo;
    if (!app.can(def.key, Act.view)) {
      return const Center(child: EmptyState('You do not have access to this module.'));
    }
    var rows = repo.list(def.key);
    if (widget.where != null) rows = rows.where(widget.where!).toList();
    final total = rows.length;
    if (_status != null && def.statusField != null) {
      rows = rows.where((r) => r[def.statusField] == _status).toList();
    }
    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      rows = rows.where((r) {
        if ('${r['id']}'.toLowerCase().contains(q)) return true;
        for (final f in def.fields) {
          final v = r[f.key];
          if (v == null) continue;
          final s = (f.type == FieldType.ref ? repo.refTitle(f.refEntity!, '$v') : '$v').toLowerCase();
          if (s.contains(q)) return true;
        }
        return false;
      }).toList();
    }
    final sortKey = _sortField ?? def.dateField ?? 'id';
    final sortAsc = _sortField == null ? (def.dateField == null) : _asc;
    rows.sort((a, b) {
      final x = a[sortKey], y = b[sortKey];
      int c;
      if (x == null && y == null) {
        c = 0;
      } else if (x == null) {
        c = 1;
      } else if (y == null) {
        c = -1;
      } else if (x is num && y is num) {
        c = x.compareTo(y);
      } else {
        final fd = def.field(sortKey);
        final xs = fd?.type == FieldType.ref ? repo.refTitle(fd!.refEntity!, '$x') : '$x';
        final ys = fd?.type == FieldType.ref ? repo.refTitle(fd!.refEntity!, '$y') : '$y';
        c = xs.toLowerCase().compareTo(ys.toLowerCase());
      }
      return sortAsc ? c : -c;
    });
    final shown = rows.take(_limit).toList();
    final canCreate = app.can(def.key, Act.create);
    final wide = MediaQuery.of(context).size.width >= 900;

    final header = <Widget>[
      if (widget.showHeader)
        PageHeader(
          title: def.title,
          subtitle: def.description.isEmpty ? '$total records' : '$total records · ${def.description}',
          icon: iconFor(def.icon),
          actions: [
            ...widget.headerActions,
            if (canCreate)
              ElevatedButton.icon(
                onPressed: () => _openForm(context),
                icon: const Icon(Icons.add, size: 18),
                label: Text('Add ${def.singular}'),
              ),
          ],
        ),
      if (widget.top != null) Padding(padding: const EdgeInsets.only(bottom: 14), child: widget.top!),
      _toolbar(context, rows.length),
      const SizedBox(height: 12),
      if (wide && shown.isNotEmpty) _tableHeader(),
    ];

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      itemCount: header.length + (shown.isEmpty ? 1 : shown.length) + (rows.length > _limit ? 1 : 0),
      itemBuilder: (context, i) {
        if (i < header.length) return header[i];
        final j = i - header.length;
        if (shown.isEmpty) return const EmptyState('No matching records. Adjust search or filters.');
        if (j >= shown.length) {
          return Center(
            child: TextButton.icon(
              onPressed: () => setState(() => _limit += 30),
              icon: const Icon(Icons.expand_more),
              label: Text('Show more (${rows.length - _limit} remaining)'),
            ),
          );
        }
        final r = shown[j];
        return Entrance(index: j, child: wide ? _tableRow(context, r) : _card(context, r));
      },
    );
  }

  Widget _toolbar(BuildContext context, int count) {
    final sortable = [
      if (def.dateField != null) def.field(def.dateField!)!,
      ...def.listFields.where((f) => f.key != def.dateField),
    ];
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
        SizedBox(
          width: 280,
          child: TextField(
            controller: _search,
            onChanged: (v) => setState(() {
              _query = v.trim();
              _limit = 30;
            }),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Search ${def.title.toLowerCase()}…',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => setState(() {
                        _search.clear();
                        _query = '';
                      }),
                    ),
            ),
          ),
        ),
        if (def.statusOptions.isNotEmpty)
          _MenuButton(
            icon: Icons.filter_alt_outlined,
            label: _status ?? 'All ${def.field(def.statusField!)!.label.toLowerCase()}',
            items: ['All', ...def.statusOptions],
            onSelected: (v) => setState(() => _status = v == 'All' ? null : v),
          ),
        _MenuButton(
          icon: Icons.sort,
          label: 'Sort: ${_sortField == null ? 'Default' : def.field(_sortField!)?.label ?? 'ID'}',
          items: ['Default', 'ID', ...sortable.map((f) => f.label)],
          onSelected: (v) => setState(() {
            if (v == 'Default') {
              _sortField = null;
            } else if (v == 'ID') {
              _sortField = 'id';
            } else {
              _sortField = sortable.firstWhere((f) => f.label == v).key;
            }
          }),
        ),
        IconButton(
          tooltip: _asc ? 'Ascending' : 'Descending',
          onPressed: _sortField == null ? null : () => setState(() => _asc = !_asc),
          icon: Icon(_asc ? Icons.arrow_upward : Icons.arrow_downward, size: 20),
        ),
        Text('$count shown', style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
      ]),
    );
  }

  List<FieldDef> get _cols {
    final cols = def.listFields.where((f) => f.key != def.statusField).toList();
    return cols.take(5).toList();
  }

  Widget _tableHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
      child: Row(children: [
        const SizedBox(width: 96, child: Text('ID', style: _th)),
        for (final f in _cols) Expanded(child: Text(f.label, style: _th, overflow: TextOverflow.ellipsis)),
        if (def.statusField != null) const SizedBox(width: 150, child: Text('Status', style: _th)),
        const SizedBox(width: 40),
      ]),
    );
  }

  static const _th = TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.muted, letterSpacing: .4);

  Widget _tableRow(BuildContext context, Rec r) {
    final repo = AppScope.read(context).repo;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassCard(
        radius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        onTap: () => _openDetail(context, r),
        child: Row(children: [
          SizedBox(
            width: 96,
            child: Text('${r['id']}',
                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.plum, fontSize: 12.5)),
          ),
          for (final f in _cols)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  f.type == FieldType.date ? fmtDate(r[f.key]) : repo.display(f, r[f.key]),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ),
          if (def.statusField != null)
            SizedBox(width: 150, child: Align(alignment: Alignment.centerLeft, child: StatusChip('${r[def.statusField] ?? ''}', dense: true))),
          SizedBox(width: 40, child: _rowMenu(context, r)),
        ]),
      ),
    );
  }

  Widget _card(BuildContext context, Rec r) {
    final repo = AppScope.read(context).repo;
    final extra = _cols.where((f) => f.key != def.titleField && f.key != def.subtitleField).take(3);
    final sub = def.subtitleField == null ? null : def.field(def.subtitleField!);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        radius: 18,
        padding: const EdgeInsets.all(14),
        onTap: () => _openDetail(context, r),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(repo.title(def.key, r),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
            if (def.statusField != null) StatusChip('${r[def.statusField] ?? ''}', dense: true),
            _rowMenu(context, r),
          ]),
          Text(
            '${r['id']}${sub != null && sub.key != def.statusField ? '  ·  ${repo.display(sub, r[sub.key])}' : ''}',
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          if (extra.isNotEmpty) const SizedBox(height: 8),
          Wrap(spacing: 14, runSpacing: 4, children: [
            for (final f in extra)
              Text.rich(TextSpan(children: [
                TextSpan(text: '${f.label}: ', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                TextSpan(
                    text: f.type == FieldType.date ? fmtDate(r[f.key]) : repo.display(f, r[f.key]),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ])),
          ]),
        ]),
      ),
    );
  }

  Widget _rowMenu(BuildContext context, Rec r) {
    final app = AppScope.read(context);
    final canEdit = app.can(def.key, Act.edit) && def.key != 'patients';
    final canDelete = app.can(def.key, Act.delete) && def.key != 'patients';
    return PopupMenuButton<String>(
      tooltip: 'Actions',
      icon: const Icon(Icons.more_vert, size: 20, color: AppColors.muted),
      onSelected: (v) async {
        if (v == 'view') _openDetail(context, r);
        if (v == 'edit') _openForm(context, existing: r);
        if (v == 'delete') await deleteRecord(context, def.key, '${r['id']}');
      },
      itemBuilder: (_) => [
        const PopupMenuItem(value: 'view', child: Text('View')),
        if (canEdit) const PopupMenuItem(value: 'edit', child: Text('Edit')),
        if (canDelete) const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: AppColors.danger))),
      ],
    );
  }

  void _openDetail(BuildContext context, Rec r) =>
      Navigator.of(context).push(fadeRoute(EntityDetailScreen(entityKey: def.key, id: '${r['id']}')));

  Future<void> _openForm(BuildContext context, {Rec? existing}) async {
    final saved = await Navigator.of(context).push<Rec>(fadeRoute(EntityFormScreen(entityKey: def.key, existing: existing)));
    if (saved != null && context.mounted) showMessage(context, '${def.singular} ${saved['id']} saved');
  }
}

class _MenuButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final List<String> items;
  final ValueChanged<String> onSelected;
  const _MenuButton({required this.icon, required this.label, required this.items, required this.onSelected});
  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
        onSelected: onSelected,
        itemBuilder: (_) => [for (final i in items) PopupMenuItem(value: i, child: Text(i))],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE4DDEA)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 18, color: AppColors.plum),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 200),
              child: Text(label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
            ),
            const Icon(Icons.arrow_drop_down, size: 18),
          ]),
        ),
      );
}

/// Shared delete flow with confirmation + friendly error for linked records.
Future<bool> deleteRecord(BuildContext context, String entityKey, String id) async {
  final def = entity(entityKey);
  final ok = await confirm(context, 'Delete ${def.singular}?', 'Delete $id permanently from this demo database?',
      ok: 'Delete', danger: true);
  if (!ok || !context.mounted) return false;
  try {
    await AppScope.read(context).repo.delete(entityKey, id);
    if (context.mounted) showMessage(context, '$id deleted');
    return true;
  } catch (e) {
    if (context.mounted) showMessage(context, '$e', error: true);
    return false;
  }
}
