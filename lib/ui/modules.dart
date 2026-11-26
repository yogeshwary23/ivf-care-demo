// Specialised module screens built on top of the generic entity list.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../auth/roles.dart';
import '../data/entities.dart';
import '../data/schema.dart';
import 'charts.dart';
import 'entity_form.dart';
import 'entity_list.dart';
import 'extras.dart';
import 'nav.dart';
import 'theme.dart';
import 'widgets.dart';

Map<String, int> countBy(List<Rec> rows, String field) {
  final m = <String, int>{};
  for (final r in rows) {
    final k = '${r[field] ?? '—'}';
    m[k] = (m[k] ?? 0) + 1;
  }
  return m;
}

Widget _chartCard(String title, Widget chart) => GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [SectionTitle(title), chart]),
    );

// ───────────────────────── Embryology lab dashboard ─────────────────────────
class EmbryologyLabScreen extends StatefulWidget {
  const EmbryologyLabScreen({super.key});
  @override
  State<EmbryologyLabScreen> createState() => _EmbryologyLabScreenState();
}

class _EmbryologyLabScreenState extends State<EmbryologyLabScreen> {
  String? _cycle;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final repo = app.repo;
    final embryos = repo.listOrEmpty('embryos');
    final oocytes = repo.listOrEmpty('oocytes');
    final fert = repo.listOrEmpty('fertilization');
    final icsi = repo.listOrEmpty('icsi');
    final mat = countBy(oocytes, 'maturity');
    final res = countBy(fert, 'result');
    final st = countBy(embryos, 'status');
    final grades = countBy(embryos.where((e) => '${e['grade']}'.length == 3).toList(), 'grade');
    final gradeKeys = grades.keys.toList()..sort((a, b) => b.compareTo(a));
    final cycleIds = embryos.map((e) => '${e['cycleId']}').toSet().toList()..sort();
    if (_cycle == null || !cycleIds.contains(_cycle)) _cycle = cycleIds.isEmpty ? null : cycleIds.last;

    final top = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ResponsiveGrid(minTileWidth: 210, children: [
        StatCard3D(label: 'MII oocytes', value: mat['MII'] ?? 0, caption: 'MI ${mat['MI'] ?? 0} · GV ${mat['GV'] ?? 0}',
            icon: Icons.circle_outlined, color: AppColors.lavender, onTap: () => Nav.go('oocytes')),
        StatCard3D(label: '2PN fertilized', value: res['2PN'] ?? 0,
            caption: '0PN/1PN/3PN ${(res['0PN'] ?? 0) + (res['1PN'] ?? 0) + (res['3PN'] ?? 0)}',
            icon: Icons.join_inner_rounded, color: AppColors.teal, onTap: () => Nav.go('fertilization')),
        StatCard3D(label: 'Embryos in culture', value: st['In Culture'] ?? 0, caption: 'Arrested ${st['Arrested'] ?? 0}',
            icon: Icons.bubble_chart_outlined, color: AppColors.rose),
        StatCard3D(label: 'Vitrified embryos', value: st['Vitrified'] ?? 0, caption: 'Transferred ${st['Transferred'] ?? 0}',
            icon: Icons.ac_unit_rounded, color: AppColors.gold, onTap: () => Nav.go('cryobank')),
        StatCard3D(label: 'ICSI cases', value: icsi.length,
            caption: '${icsi.where((i) => i['status'] != 'Completed').length} open',
            icon: Icons.colorize_outlined, color: AppColors.plum, onTap: () => Nav.go('icsi')),
      ]),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (context, c) {
        final a = _chartCard('Blastocyst grade distribution (sample)', BarChart(
          labels: gradeKeys,
          series: [ChartSeries('Embryos', AppColors.lavender, [for (final g in gradeKeys) grades[g]!.toDouble()])],
        ));
        final b = _chartCard('Fertilization observations', DonutChart(centerLabel: 'checks', segments: [
          for (final e in res.entries)
            (e.key, e.value.toDouble(), e.key == '2PN' ? AppColors.teal : (e.key == 'Pending' ? AppColors.gold : AppColors.rose)),
        ]));
        return c.maxWidth > 900
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 3, child: a), const SizedBox(width: 14), Expanded(flex: 2, child: b)])
            : Column(children: [a, const SizedBox(height: 14), b]);
      }),
      const SizedBox(height: 14),
      GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionTitle('Embryo development timeline by cycle',
              trailing: cycleIds.isEmpty
                  ? null
                  : DropdownButton<String>(
                      isExpanded: true,
                      value: _cycle,
                      underline: const SizedBox.shrink(),
                      items: [for (final c in cycleIds) DropdownMenuItem(value: c, child: Text('$c · ${repo.refTitle('couples', '${repo.get('cycles', c)?['coupleId']}')}', overflow: TextOverflow.ellipsis))],
                      onChanged: (v) => setState(() => _cycle = v),
                    )),
          if (_cycle != null) EmbryoBoard(embryos: embryos.where((e) => e['cycleId'] == _cycle).toList()),
          const SizedBox(height: 8),
          const Text('Tap an embryo to open its day-by-day record. Grades are user-entered sample values.',
              style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
        ]),
      ),
      const SizedBox(height: 14),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final m in ['oocytes', 'fertilization', 'icsi', 'semen', 'cryobank'])
          if (app.can(m, Act.view))
            OutlinedButton.icon(
              onPressed: () => Nav.go(m),
              icon: Icon(iconFor(entity(m).icon), size: 18),
              label: Text(entity(m).title),
            ),
      ]),
      const SizedBox(height: 18),
      const SectionTitle('All embryo records'),
    ]);
    return EntityListScreen(
      entityKey: 'embryos',
      top: top,
      headerActions: const [],
    );
  }
}

// ───────────────────────── Cryobank ─────────────────────────
class CryobankScreen extends StatelessWidget {
  const CryobankScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context).repo;
    final rows = repo.list('cryobank');
    final stored = rows.where((r) => r['status'] == 'Stored').toList();
    final byType = countBy(stored, 'sampleType');
    final now = DateTime.now();
    final alerts = stored.where((r) {
      final d = DateTime.tryParse('${r['renewalDate']}');
      return d != null && d.difference(now).inDays < 30;
    }).toList()
      ..sort((a, b) => '${a['renewalDate']}'.compareTo('${b['renewalDate']}'));
    final top = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ResponsiveGrid(minTileWidth: 210, children: [
        StatCard3D(label: 'Frozen embryos', value: byType['Embryo'] ?? 0, icon: Icons.bubble_chart_outlined, color: AppColors.lavender),
        StatCard3D(label: 'Frozen oocytes', value: byType['Oocyte'] ?? 0, icon: Icons.circle_outlined, color: AppColors.rose),
        StatCard3D(label: 'Frozen semen samples', value: byType['Semen'] ?? 0, icon: Icons.water_drop_outlined, color: AppColors.teal),
        StatCard3D(label: 'Renewal alerts', value: alerts.length, icon: Icons.notification_important_outlined,
            color: alerts.isEmpty ? AppColors.teal : AppColors.danger, caption: 'due within 30 days / overdue'),
      ]),
      const SizedBox(height: 14),
      const TankMonitor(),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (context, c) {
        final map = _chartCard('Storage map · Tank → Canister (tap to inspect)', StorageMap(rows: stored));
        final al = _chartCard('Renewal alerts', Column(children: [
          if (alerts.isEmpty) const Text('No renewals due in the next 30 days.', style: TextStyle(color: AppColors.muted)),
          for (final a in alerts)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.ac_unit, color: DateTime.parse('${a['renewalDate']}').isBefore(now) ? AppColors.danger : AppColors.warn),
              title: Text('${a['id']} · ${a['sampleType']} · ${repo.refTitle('couples', '${a['coupleId']}')}',
                  style: const TextStyle(fontSize: 13)),
              subtitle: Text('Renewal ${fmtDate(a['renewalDate'])} · consent ${a['consentStatus'] ?? '—'}'),
              onTap: () => openRecord(context, 'cryobank', '${a['id']}'),
            ),
        ]));
        return c.maxWidth > 900
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 3, child: map), const SizedBox(width: 14), Expanded(flex: 2, child: al)])
            : Column(children: [map, const SizedBox(height: 14), al]);
      }),
      const SizedBox(height: 18),
      const SectionTitle('Storage inventory & sample search'),
    ]);
    return EntityListScreen(entityKey: 'cryobank', top: top);
  }
}

class StorageMap extends StatelessWidget {
  final List<Rec> rows;
  const StorageMap({super.key, required this.rows});
  @override
  Widget build(BuildContext context) {
    final tanks = entity('cryobank').field('tank')!.options;
    final cans = entity('cryobank').field('canister')!.options;
    return Wrap(spacing: 14, runSpacing: 14, children: [
      for (final t in tanks)
        Container(
          width: 170,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Color(0xFFEFF6FA), Color(0xFFDDEBF3)]),
            border: Border.all(color: const Color(0xFFC7DCE8)),
            boxShadow: [BoxShadow(color: const Color(0xFF7FA9C2).withOpacity(.25), blurRadius: 12, offset: const Offset(0, 6))],
          ),
          child: Column(children: [
            Row(children: [
              const Icon(Icons.propane_tank_outlined, size: 18, color: Color(0xFF3D6E8A)),
              const SizedBox(width: 6),
              Text('Tank $t', style: const TextStyle(fontWeight: FontWeight.w800)),
              const Spacer(),
              Text('${rows.where((r) => r['tank'] == t).length}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            ]),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              children: [
                for (final c in cans)
                  Builder(builder: (context) {
                    final items = rows.where((r) => r['tank'] == t && r['canister'] == c).toList();
                    final n = items.length;
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _show(context, t, c, items),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: n == 0 ? Colors.white : Color.lerp(AppColors.teal, AppColors.lavender, math.min(n, 4) / 4)!.withOpacity(.25 + n * .12),
                          border: Border.all(color: Colors.white),
                        ),
                        child: Center(
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Text(c, style: const TextStyle(fontSize: 10.5, color: AppColors.muted)),
                            Text('$n', style: const TextStyle(fontWeight: FontWeight.w800)),
                          ]),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ]),
        ),
    ]);
  }

  void _show(BuildContext context, String t, String c, List<Rec> items) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Tank $t › Canister $c', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (items.isEmpty) const Text('Empty canister (demo).'),
          for (final r in items)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.ac_unit, color: AppColors.teal),
              title: Text('${r['id']} · ${r['sampleType']} · ${r['sampleRef']}'),
              subtitle: Text('${r['goblet']} › ${r['cane']} › ${r['straw']} · renewal ${fmtDate(r['renewalDate'])}'),
              onTap: () {
                Navigator.pop(ctx);
                openRecord(context, 'cryobank', '${r['id']}');
              },
            ),
        ]),
      ),
    );
  }
}

/// SIMULATED liquid-nitrogen tank monitor (random walk, not real telemetry).
class TankMonitor extends StatefulWidget {
  const TankMonitor({super.key});
  @override
  State<TankMonitor> createState() => _TankMonitorState();
}

class _TankMonitorState extends State<TankMonitor> {
  final _rnd = math.Random(3);
  final _temp = <double>[-196.0, -195.8, -196.1, -195.6];
  final _level = <double>[82, 67, 34, 58];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted) return;
      setState(() {
        for (var i = 0; i < 4; i++) {
          _level[i] = math.max(5, _level[i] - (i == 2 ? .35 : .05) * _rnd.nextDouble());
          _temp[i] = -196 + (_rnd.nextDouble() - .5) * .6 + (_level[i] < 25 ? 1.2 : 0);
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SectionTitle('Tank monitoring', trailing: DemoBadge(text: 'SIMULATED VALUES')),
        ResponsiveGrid(minTileWidth: 200, children: [
          for (var i = 0; i < 4; i++)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _level[i] < 30 ? AppColors.danger.withOpacity(.07) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _level[i] < 30 ? AppColors.danger.withOpacity(.5) : const Color(0xFFE6E0EC)),
              ),
              child: Row(children: [
                SizedBox(
                  width: 26,
                  height: 64,
                  child: Stack(alignment: Alignment.bottomCenter, children: [
                    Container(decoration: BoxDecoration(color: const Color(0xFFEDF2F6), borderRadius: BorderRadius.circular(8))),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 600),
                      height: 64 * _level[i] / 100,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: _level[i] < 30 ? [AppColors.rose, AppColors.danger] : [const Color(0xFF9FD8F0), const Color(0xFF4A9CC4)],
                        ),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Tank T${i + 1}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text('${_temp[i].toStringAsFixed(1)} °C', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    Text('LN₂ level ${_level[i].toStringAsFixed(0)}%', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    if (_level[i] < 30)
                      const Text('LN₂ LOW – simulated alert', style: TextStyle(fontSize: 11, color: AppColors.danger, fontWeight: FontWeight.w700)),
                  ]),
                ),
                if (_level[i] < 30)
                  IconButton(
                    tooltip: 'Record refill (simulated)',
                    icon: const Icon(Icons.local_gas_station_outlined, color: AppColors.danger),
                    onPressed: () {
                      setState(() => _level[i] = 95);
                      showMessage(context, 'Tank T${i + 1} refill recorded (simulated)');
                    },
                  ),
              ]),
            ),
        ]),
        const SizedBox(height: 6),
        const Text('Temperature and LN₂ readings are SIMULATED demo values – no sensors are connected.',
            style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
      ]),
    );
  }
}

// ───────────────────────── Appointments: calendar + daily schedule ─────────────────────────
class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});
  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  late DateTime _month;
  late DateTime _day;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _month = DateTime(n.year, n.month);
    _day = DateTime(n.year, n.month, n.day);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final repo = app.repo;
    final rows = repo.list('appointments');
    final byDate = <String, List<Rec>>{};
    for (final r in rows) {
      byDate.putIfAbsent('${r['date']}', () => []).add(r);
    }
    final dayRows = (byDate[isoDate(_day)] ?? [])..sort((a, b) => '${a['time']}'.compareTo('${b['time']}'));
    final cal = GlassCard(
      child: Column(children: [
        Row(children: [
          IconButton(onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)), icon: const Icon(Icons.chevron_left)),
          Expanded(
            child: Text('${monthName(_month.month)} ${_month.year}',
                textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ),
          IconButton(onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1)), icon: const Icon(Icons.chevron_right)),
          TextButton(
            onPressed: () => setState(() {
              final n = DateTime.now();
              _month = DateTime(n.year, n.month);
              _day = DateTime(n.year, n.month, n.day);
            }),
            child: const Text('Today'),
          ),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          for (final d in const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
            Expanded(child: Center(child: Text(d, style: const TextStyle(fontSize: 11.5, color: AppColors.muted, fontWeight: FontWeight.w700)))),
        ]),
        const SizedBox(height: 6),
        _grid(byDate),
      ]),
    );
    final schedule = GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionTitle('Daily schedule · ${fmtDate(isoDate(_day))}',
            trailing: app.can('appointments', Act.create)
                ? IconButton(
                    tooltip: 'Book on this day',
                    icon: const Icon(Icons.add_circle, color: AppColors.plum),
                    onPressed: () => _book(context),
                  )
                : null),
        if (dayRows.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('No appointments.', style: TextStyle(color: AppColors.muted))),
        for (final a in dayRows)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => openRecord(context, 'appointments', '${a['id']}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Container(
                  width: 58,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(color: AppColors.lavender.withOpacity(.14), borderRadius: BorderRadius.circular(10)),
                  child: Text('${a['time']}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.plum)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${a['type']} · ${repo.refTitle('couples', '${a['coupleId']}')}',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    Text(repo.refTitle('staff', '${a['doctorId']}'), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ]),
                ),
                StatusChip('${a['status']}', dense: true),
              ]),
            ),
          ),
      ]),
    );
    final top = LayoutBuilder(builder: (context, c) => c.maxWidth > 900
        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 3, child: cal),
            const SizedBox(width: 14),
            Expanded(flex: 2, child: schedule),
          ])
        : Column(children: [cal, const SizedBox(height: 14), schedule]));
    return EntityListScreen(entityKey: 'appointments', top: Column(children: [top, const SizedBox(height: 18), const SectionTitle('All appointments')]));
  }

  Widget _grid(Map<String, List<Rec>> byDate) {
    final first = DateTime(_month.year, _month.month, 1);
    final lead = first.weekday - 1;
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final cells = lead + days;
    final rowsN = (cells / 7).ceil();
    final today = isoDate(DateTime.now());
    return Column(children: [
      for (var r = 0; r < rowsN; r++)
        Row(children: [
          for (var c = 0; c < 7; c++)
            Expanded(
              child: Builder(builder: (context) {
                final i = r * 7 + c - lead + 1;
                if (i < 1 || i > days) return const SizedBox(height: 54);
                final d = DateTime(_month.year, _month.month, i);
                final key = isoDate(d);
                final n = byDate[key]?.length ?? 0;
                final sel = key == isoDate(_day);
                return Padding(
                  padding: const EdgeInsets.all(2),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _day = d),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 50,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: sel ? AppColors.heroGradient : null,
                        color: sel ? null : (key == today ? AppColors.gold.withOpacity(.18) : Colors.white.withOpacity(.6)),
                        border: Border.all(color: key == today ? AppColors.gold : const Color(0xFFEDE6F1)),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text('$i', style: TextStyle(fontWeight: FontWeight.w700, color: sel ? Colors.white : AppColors.ink)),
                        if (n > 0)
                          Container(
                            margin: const EdgeInsets.only(top: 3),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: sel ? AppColors.gold : AppColors.lavender,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text('$n', style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w800)),
                          ),
                      ]),
                    ),
                  ),
                );
              }),
            ),
        ]),
    ]);
  }

  Future<void> _book(BuildContext context) async {
    final saved = await Navigator.of(context).push<Rec>(fadeRoute(EntityFormScreen(
      entityKey: 'appointments',
      prefill: {'date': isoDate(_day), 'time': '10:00', 'status': 'Scheduled'},
    )));
    if (saved != null && context.mounted) showMessage(context, 'Appointment ${saved['id']} booked');
  }
}

// ───────────────────────── Billing ─────────────────────────
class BillingScreen extends StatelessWidget {
  const BillingScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context).repo;
    final inv = repo.list('invoices');
    num sum(String k) => inv.fold<num>(0, (a, r) => a + ((r[k] ?? 0) as num));
    final billed = sum('total'), paid = sum('paid');
    final st = countBy(inv, 'status');
    final now = DateTime.now();
    final months = [for (var i = 5; i >= 0; i--) DateTime(now.year, now.month - i)];
    final billedM = <double>[], paidM = <double>[];
    for (final m in months) {
      final rows = inv.where((r) {
        final d = DateTime.tryParse('${r['date']}');
        return d != null && d.year == m.year && d.month == m.month;
      });
      billedM.add(rows.fold<double>(0, (a, r) => a + ((r['total'] ?? 0) as num).toDouble()));
      paidM.add(rows.fold<double>(0, (a, r) => a + ((r['paid'] ?? 0) as num).toDouble()));
    }
    final top = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ResponsiveGrid(minTileWidth: 220, children: [
        StatCard3D(label: 'Total billed', value: billed, rupee: true, icon: Icons.receipt_long_outlined, color: AppColors.plum),
        StatCard3D(label: 'Collected', value: paid, rupee: true, icon: Icons.account_balance_wallet_outlined, color: AppColors.teal),
        StatCard3D(label: 'Outstanding', value: billed - paid, rupee: true, icon: Icons.pending_actions_outlined, color: AppColors.warn),
        StatCard3D(label: 'Pending / partial invoices', value: (st['Pending'] ?? 0) + (st['Partially Paid'] ?? 0),
            caption: 'Pending ${st['Pending'] ?? 0} · Partial ${st['Partially Paid'] ?? 0}',
            icon: Icons.warning_amber_rounded, color: AppColors.rose),
      ]),
      const SizedBox(height: 14),
      _chartCard('Billing vs collection – last 6 months (₹, demo)', BarChart(
        labels: [for (final m in months) monthName(m.month)],
        series: [ChartSeries('Billed', AppColors.lavender, billedM), ChartSeries('Collected', AppColors.teal, paidM)],
      )),
      const SizedBox(height: 10),
      const InfoBanner('Fictional INR amounts. Payments are simulated – no real payment gateway is integrated.'),
      const SizedBox(height: 18),
      const SectionTitle('Invoices'),
    ]);
    return EntityListScreen(
      entityKey: 'invoices',
      top: top,
      headerActions: [
        if (AppScope.of(context).can('packages', Act.view))
          OutlinedButton.icon(onPressed: () => Nav.go('packages'), icon: const Icon(Icons.inventory_2_outlined, size: 18), label: const Text('IVF packages')),
      ],
    );
  }
}

// ───────────────────────── Stimulation ─────────────────────────
class StimulationScreen extends StatefulWidget {
  const StimulationScreen({super.key});
  @override
  State<StimulationScreen> createState() => _StimulationScreenState();
}

class _StimulationScreenState extends State<StimulationScreen> {
  String? _cycle;
  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context).repo;
    final rows = repo.list('stimulation');
    final ids = rows.map((r) => '${r['cycleId']}').toSet().toList()..sort();
    if (_cycle == null || !ids.contains(_cycle)) _cycle = ids.isEmpty ? null : ids.last;
    final top = GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionTitle('Follicle monitoring chart',
            trailing: ids.isEmpty
                ? null
                : DropdownButton<String>(
                    isExpanded: true,
                    value: _cycle,
                    underline: const SizedBox.shrink(),
                    items: [for (final c in ids) DropdownMenuItem(value: c, child: Text(repo.refTitle('cycles', c), overflow: TextOverflow.ellipsis))],
                    onChanged: (v) => setState(() => _cycle = v),
                  )),
        if (_cycle != null) FollicleChart(cycleId: _cycle!) else const EmptyState('No monitoring data.'),
        const SizedBox(height: 6),
        const Text('All values are fictional, staff-entered demonstration values. No doses or instructions are generated.',
            style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
      ]),
    );
    return EntityListScreen(entityKey: 'stimulation', top: Column(children: [top, const SizedBox(height: 18), const SectionTitle('Monitoring visits')]));
  }
}
