// Module-specific panels shown on detail screens (timelines, workflows, invoice).
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../auth/roles.dart';
import '../data/entities.dart';
import '../data/repository.dart';
import '../data/schema.dart';
import '../data/seed.dart';
import 'charts.dart';
import 'entity_detail.dart';
import 'print/printing.dart';
import 'theme.dart';
import 'widgets.dart';

typedef ExtraBuilder = Widget Function(BuildContext context, Rec r);

final Map<String, ExtraBuilder> detailExtras = {
  'couples': (c, r) => CoupleProfilePanel(couple: r),
  'cycles': (c, r) => CyclePanel(cycle: r),
  'embryos': (c, r) => EmbryoTimelinePanel(embryo: r),
  'invoices': (c, r) => InvoicePanel(invoice: r),
  'opu': (c, r) => _WorkflowPanel(entityKey: 'opu', rec: r, title: 'OPU procedure workflow'),
  'icsi': (c, r) => _WorkflowPanel(entityKey: 'icsi', rec: r, title: 'ICSI procedure workflow'),
  'consents': (c, r) => ConsentPanel(consent: r),
  'appointments': (c, r) => AppointmentActions(appt: r),
  'cryobank': (c, r) => CryoLocationPanel(rec: r),
  'pregnancy': (c, r) => const InfoBanner(
      'Sample results are recorded by staff. IVF CARE does not interpret results or make medical recommendations.',
      icon: Icons.health_and_safety_outlined),
  'outcomes': (c, r) => CycleComparisonPanel(coupleId: '${r['coupleId']}'),
  'femaleInvestigations': (c, r) =>
      const InfoBanner('Sample investigation values – shown as entered, without automatic diagnosis.'),
  'maleInvestigations': (c, r) =>
      const InfoBanner('Sample investigation values – shown as entered, without automatic diagnosis.'),
};

void openRecord(BuildContext context, String entityKey, String id) =>
    Navigator.of(context).push(fadeRoute(EntityDetailScreen(entityKey: entityKey, id: id)));

// ───────────────────────── Couple profile ─────────────────────────
class CoupleProfilePanel extends StatelessWidget {
  final Rec couple;
  const CoupleProfilePanel({super.key, required this.couple});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final repo = app.repo;
    final cycles = repo.where('cycles', 'coupleId', couple['id']);
    cycles.sort((a, b) => '${b['startDate']}'.compareTo('${a['startDate']}'));
    final active = cycles.where((c) => c['status'] == 'Active').toList();
    final timeline = repo.coupleTimeline('${couple['id']}');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ResponsiveGrid(minTileWidth: 320, children: [
        _partner('Female Partner', Icons.female, AppColors.rose, couple['femalePatientId'], couple['femaleName'],
            couple['femaleDob'], couple['femaleBlood'], couple['femalePhone']),
        _partner('Male Partner', Icons.male, AppColors.teal, couple['malePatientId'], couple['maleName'],
            couple['maleDob'], couple['maleBlood'], couple['malePhone']),
      ]),
      const SizedBox(height: 14),
      if (active.isNotEmpty) ...[
        GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SectionTitle('Current treatment progress – ${active.first['id']} (${active.first['cycleType']})',
                trailing: TextButton(
                    onPressed: () => openRecord(context, 'cycles', '${active.first['id']}'), child: const Text('Open cycle'))),
            StageStepper(stages: cycleStages, current: cycleStages.indexOf('${active.first['stage']}')),
          ]),
        ),
        const SizedBox(height: 14),
      ],
      LayoutBuilder(builder: (context, c) {
        final history = GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SectionTitle('Treatment history'),
            if (cycles.isEmpty) const Text('No treatment cycles yet.', style: TextStyle(color: AppColors.muted)),
            for (final cy in cycles)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: AppColors.lavender.withOpacity(.15),
                  child: Text('${cy['cycleNumber'] ?? 1}',
                      style: const TextStyle(color: AppColors.plum, fontWeight: FontWeight.w800)),
                ),
                title: Text('${cy['id']} · ${cy['cycleType']} · ${cy['protocol'] ?? ''}',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                subtitle: Text('Started ${fmtDate(cy['startDate'])} · ${cy['stage']}', style: const TextStyle(fontSize: 12)),
                trailing: StatusChip('${cy['status']}', dense: true),
                onTap: () => openRecord(context, 'cycles', '${cy['id']}'),
              ),
          ]),
        );
        final tl = GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SectionTitle('Medical timeline (${timeline.length})'),
            if (timeline.isEmpty) const Text('No events yet.', style: TextStyle(color: AppColors.muted)),
            for (var i = 0; i < math.min(timeline.length, 25); i++) _timelineItem(context, timeline[i], i == math.min(timeline.length, 25) - 1),
            if (timeline.length > 25)
              Text('+ ${timeline.length - 25} older events', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ]),
        );
        if (c.maxWidth > 860) {
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: history),
            const SizedBox(width: 14),
            Expanded(child: tl),
          ]);
        }
        return Column(children: [history, const SizedBox(height: 14), tl]);
      }),
    ]);
  }

  Widget _timelineItem(BuildContext context, ({String entityKey, Rec rec, String date}) e, bool last) {
    final def = entity(e.entityKey);
    final repo = AppScope.read(context).repo;
    final status = def.statusField == null ? null : e.rec[def.statusField];
    return InkWell(
      onTap: () => openRecord(context, e.entityKey, '${e.rec['id']}'),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: 34,
            child: Column(children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.status('$status').withOpacity(.15),
                    border: Border.all(color: AppColors.status('$status').withOpacity(.5))),
                child: Icon(iconFor(def.icon), size: 14, color: AppColors.plum),
              ),
              if (!last) Expanded(child: Container(width: 2, color: const Color(0xFFE9E2EF))),
            ]),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${def.singular} · ${repo.title(e.entityKey, e.rec)}',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                Text('${fmtDate(e.date)} · ${e.rec['id']}${status != null ? ' · $status' : ''}',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _partner(String label, IconData icon, Color color, dynamic pid, dynamic name, dynamic dob, dynamic blood,
      dynamic phone) {
    return Tilt3D(
      child: GlassCard(
        child: Row(children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [Color.lerp(color, Colors.white, .4)!, color], center: const Alignment(-.3, -.4)),
              boxShadow: [BoxShadow(color: color.withOpacity(.4), blurRadius: 14, offset: const Offset(0, 6))],
            ),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.muted, fontWeight: FontWeight.w600)),
              Text('${name ?? '—'}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Wrap(spacing: 12, runSpacing: 2, children: [
                Text('ID ${pid ?? '—'}', style: const TextStyle(fontSize: 12)),
                Text('Age ${ageFromDob(dob as String?) ?? '—'}', style: const TextStyle(fontSize: 12)),
                Text('Blood ${blood ?? '—'}', style: const TextStyle(fontSize: 12)),
                Text('${phone ?? ''}', style: const TextStyle(fontSize: 12)),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ───────────────────────── IVF cycle ─────────────────────────
class CyclePanel extends StatelessWidget {
  final Rec cycle;
  const CyclePanel({super.key, required this.cycle});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final repo = app.repo;
    final idx = cycleStages.indexOf('${cycle['stage']}');
    final canEdit = app.can('cycles', Act.edit);
    final embryos = repo.where('embryos', 'cycleId', cycle['id']);
    final oocytes = repo.where('oocytes', 'cycleId', cycle['id']);
    final opu = repo.where('opu', 'cycleId', cycle['id']);
    final transfers = repo.where('transfers', 'cycleId', cycle['id']);
    final mii = oocytes.where((o) => o['maturity'] == 'MII').length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionTitle('IVF cycle timeline',
              trailing: canEdit && cycle['status'] == 'Active' && idx < cycleStages.length - 1
                  ? ElevatedButton.icon(
                      onPressed: () async {
                        final next = cycleStages[idx + 1];
                        final ok = await confirm(context, 'Advance stage?', 'Move ${cycle['id']} to "$next"?');
                        if (!ok || !context.mounted) return;
                        try {
                          await repo.updateField('cycles', '${cycle['id']}', 'stage', next);
                          if (context.mounted) showMessage(context, 'Stage updated to $next');
                        } catch (e) {
                          if (context.mounted) showMessage(context, '$e', error: true);
                        }
                      },
                      icon: const Icon(Icons.skip_next_rounded, size: 18),
                      label: const Text('Advance stage'),
                    )
                  : null),
          StageStepper(stages: cycleStages, current: idx < 0 ? 0 : idx, cancelled: cycle['status'] == 'Cancelled'),
        ]),
      ),
      const SizedBox(height: 14),
      ResponsiveGrid(minTileWidth: 200, children: [
        StatCard3D(label: 'OPU records', value: opu.length, icon: Icons.vaccines_outlined, color: AppColors.rose),
        StatCard3D(label: 'Oocytes (MII)', value: oocytes.length, suffix: ' ($mii)', icon: Icons.circle_outlined, color: AppColors.lavender),
        StatCard3D(label: 'Embryos', value: embryos.length, icon: Icons.bubble_chart_outlined, color: AppColors.teal),
        StatCard3D(label: 'Transfers', value: transfers.length, icon: Icons.move_down_rounded, color: AppColors.gold),
      ]),
      const SizedBox(height: 14),
      if (app.can('stimulation', Act.view))
        GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SectionTitle('Follicular monitoring (sample values)'),
            FollicleChart(cycleId: '${cycle['id']}'),
          ]),
        ),
      if (embryos.isNotEmpty) ...[
        const SizedBox(height: 14),
        GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SectionTitle('Embryo development board'),
            EmbryoBoard(embryos: embryos),
          ]),
        ),
      ],
    ]);
  }
}

/// Follicle chart for one cycle: lead follicle & endometrium lines + R/L follicle counts.
class FollicleChart extends StatelessWidget {
  final String cycleId;
  const FollicleChart({super.key, required this.cycleId});
  @override
  Widget build(BuildContext context) {
    final rows = AppScope.of(context).repo.where('stimulation', 'cycleId', cycleId)
      ..sort((a, b) => ((a['stimDay'] ?? 0) as num).compareTo((b['stimDay'] ?? 0) as num));
    if (rows.isEmpty) return const EmptyState('No monitoring visits recorded for this cycle yet.');
    double? n(dynamic v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}');
    final labels = [for (final r in rows) 'D${r['stimDay']}'];
    return LayoutBuilder(builder: (context, c) {
      final line = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Lead follicle & endometrium (mm)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        LineChart(labels: labels, height: 200, area: false, series: [
          ChartSeries('Lead follicle (mm)', AppColors.lavender, [for (final r in rows) n(r['leadFollicle'])]),
          ChartSeries('Endometrium (mm)', AppColors.rose, [for (final r in rows) n(r['endometrium'])]),
        ]),
      ]);
      final bars = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Follicle count per ovary', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        BarChart(labels: labels, height: 200, series: [
          ChartSeries('Right ovary', AppColors.teal, [for (final r in rows) n(r['rightCount'])]),
          ChartSeries('Left ovary', AppColors.gold, [for (final r in rows) n(r['leftCount'])]),
        ]),
      ]);
      if (c.maxWidth > 760) {
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: line),
          const SizedBox(width: 20),
          Expanded(child: bars),
        ]);
      }
      return Column(children: [line, const SizedBox(height: 16), bars]);
    });
  }
}

/// Day-by-day grid of embryos (Day 1 → Day 6) – the embryology timeline.
class EmbryoBoard extends StatelessWidget {
  final List<Rec> embryos;
  const EmbryoBoard({super.key, required this.embryos});
  @override
  Widget build(BuildContext context) {
    const days = ['Day 1', 'Day 2', 'Day 3', 'Day 5', 'Day 6'];
    String cell(Rec e, int d) {
      switch (d) {
        case 0:
          return e['day1'] == null ? '—' : '2PN';
        case 1:
          return '${e['day2'] ?? '—'}'.replaceAll('[DEMO DATA] ', '').split(',').first;
        case 2:
          return e['day3Cells'] == null ? '—' : '${e['day3Cells']}c · ${e['day3Frag'] ?? ''}';
        case 3:
          return e['day5Expansion'] == null ? '—' : '${e['day5Expansion']}${e['day5Icm'] ?? ''}${e['day5Te'] ?? ''}';
        default:
          return '${e['day6Notes'] ?? ''}'.isEmpty ? '—' : 'Observed';
      }
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        showCheckboxColumn: false,
        headingRowHeight: 38,
        dataRowMinHeight: 40,
        dataRowMaxHeight: 48,
        columnSpacing: 22,
        columns: [
          const DataColumn(label: Text('Embryo')),
          for (final d in days) DataColumn(label: Text(d)),
          const DataColumn(label: Text('Grade')),
          const DataColumn(label: Text('Status')),
        ],
        rows: [
          for (final e in embryos)
            DataRow(
              onSelectChanged: (_) => openRecord(context, 'embryos', '${e['id']}'),
              cells: [
                DataCell(Text('${e['id']}', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.plum))),
                for (var d = 0; d < days.length; d++)
                  DataCell(Opacity(
                    opacity: (e['currentDay'] ?? 0) as num >= [1, 2, 3, 5, 6][d] ? 1 : .35,
                    child: Text(cell(e, d), style: const TextStyle(fontSize: 12.5)),
                  )),
                DataCell(Text('${e['grade'] ?? '—'}', style: const TextStyle(fontWeight: FontWeight.w800))),
                DataCell(StatusChip('${e['status']}', dense: true)),
              ],
            ),
        ],
      ),
    );
  }
}

// ───────────────────────── Embryo development timeline ─────────────────────────
class EmbryoTimelinePanel extends StatelessWidget {
  final Rec embryo;
  const EmbryoTimelinePanel({super.key, required this.embryo});
  @override
  Widget build(BuildContext context) {
    final cur = ((embryo['currentDay'] ?? 0) as num).toInt();
    final exp = int.tryParse('${embryo['day5Expansion'] ?? ''}');
    final arrested = embryo['status'] == 'Arrested';
    final stages = <(String, int, String)>[
      ('Day 1', 1, 'Fertilization: ${_clean(embryo['day1'])}'),
      ('Day 2', 2, 'Cleavage: ${_clean(embryo['day2'])}'),
      ('Day 3', 3, 'Cells: ${embryo['day3Cells'] ?? '—'} · Frag: ${embryo['day3Frag'] ?? '—'}\n${_clean(embryo['day3Notes'])}'),
      ('Day 5', 5, exp == null ? 'Blastocyst not recorded' : 'Expansion $exp · ICM ${embryo['day5Icm'] ?? '—'} · TE ${embryo['day5Te'] ?? '—'}'),
      ('Day 6', 6, _clean(embryo['day6Notes'])),
    ];
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionTitle('Embryo development timeline · recorded grade ${embryo['grade'] ?? '—'}'),
        const InfoBanner(
          'Illustrations are generic artwork for orientation only – NOT laboratory images. '
          'All observations and grades are sample records entered by the demo user; no AI scoring is used.',
          icon: Icons.warning_amber_rounded,
          color: AppColors.gold,
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final s in stages)
              Container(
                width: 170,
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cur >= s.$2 ? Colors.white : const Color(0xFFF6F2F8),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: cur >= s.$2 ? AppColors.lavender.withOpacity(.5) : const Color(0xFFE9E2EF)),
                ),
                child: Column(children: [
                  Text(s.$1, style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Opacity(
                    opacity: cur >= s.$2 ? 1 : .3,
                    child: SizedBox(
                      width: 96,
                      height: 96,
                      child: CustomPaint(
                        painter: EmbryoIllustrationPainter(
                          day: s.$2,
                          cells: ((embryo['day3Cells'] ?? 8) as num).toInt(),
                          expansion: exp ?? 3,
                          arrested: arrested && s.$2 > 3,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(cur >= s.$2 ? s.$3 : 'Not yet observed',
                      textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, color: AppColors.ink)),
                ]),
              ),
          ]),
        ),
      ]),
    );
  }

  static String _clean(dynamic v) {
    final s = '${v ?? ''}'.replaceAll('[DEMO DATA] ', '').trim();
    return s.isEmpty ? '—' : s;
  }
}

/// Generic schematic drawing (illustrative only).
class EmbryoIllustrationPainter extends CustomPainter {
  final int day;
  final int cells;
  final int expansion;
  final bool arrested;
  EmbryoIllustrationPainter({required this.day, required this.cells, required this.expansion, this.arrested = false});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final scale = day >= 5 ? (0.80 + expansion * 0.035) : 0.78;
    final r = size.shortestSide / 2 * scale;
    final zona = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = day >= 5 && expansion >= 5 ? 1.5 : 4
      ..color = AppColors.lavender.withOpacity(.55);
    canvas.drawCircle(c, r, Paint()..shader = RadialGradient(colors: [Colors.white, AppColors.beige])
        .createShader(Rect.fromCircle(center: c, radius: r)));
    canvas.drawCircle(c, r, zona);
    Paint sphere(Offset o, double rr) => Paint()
      ..shader = RadialGradient(
        center: const Alignment(-.4, -.4),
        colors: [Colors.white, arrested ? const Color(0xFFCBBFC9) : AppColors.rose.withOpacity(.85), AppColors.plum.withOpacity(.55)],
        stops: const [0, .6, 1],
      ).createShader(Rect.fromCircle(center: o, radius: rr));
    if (day == 1) {
      canvas.drawCircle(c, r * .82, sphere(c, r * .82));
      for (final dx in [-.22, .22]) {
        final o = c + Offset(r * dx, 0);
        canvas.drawCircle(o, r * .17, Paint()..color = Colors.white.withOpacity(.85));
        canvas.drawCircle(o, r * .17, Paint()..style = PaintingStyle.stroke..color = AppColors.plum.withOpacity(.6));
      }
      return;
    }
    if (day <= 3) {
      final n = day == 2 ? 4 : cells.clamp(2, 10);
      final cr = r * (n <= 4 ? .38 : .27);
      for (var i = 0; i < n; i++) {
        final a = i / n * math.pi * 2 + .3;
        final dist = n <= 2 ? r * .36 : r * .40;
        final o = c + Offset(math.cos(a) * dist, math.sin(a) * dist);
        canvas.drawCircle(o, cr, sphere(o, cr));
      }
      return;
    }
    // blastocyst: cavity + trophectoderm ring + ICM cluster
    canvas.drawCircle(c, r * .9, Paint()..color = const Color(0xFFEFF7F6));
    for (var i = 0; i < 22; i++) {
      final a = i / 22 * math.pi * 2;
      final o = c + Offset(math.cos(a) * r * .86, math.sin(a) * r * .86);
      canvas.drawCircle(o, r * .1, sphere(o, r * .1));
    }
    final icm = c + Offset(-r * .35, -r * .3);
    for (var i = 0; i < 6; i++) {
      final a = i / 6 * math.pi * 2;
      final o = icm + Offset(math.cos(a) * r * .12, math.sin(a) * r * .12);
      canvas.drawCircle(o, r * .13, sphere(o, r * .13));
    }
  }

  @override
  bool shouldRepaint(covariant EmbryoIllustrationPainter o) =>
      o.day != day || o.cells != cells || o.expansion != expansion || o.arrested != arrested;
}

// ───────────────────────── Workflow (OPU / ICSI) ─────────────────────────
class _WorkflowPanel extends StatelessWidget {
  final String entityKey;
  final Rec rec;
  final String title;
  const _WorkflowPanel({required this.entityKey, required this.rec, required this.title});
  @override
  Widget build(BuildContext context) {
    final def = entity(entityKey);
    final opts = def.statusOptions.where((s) => s != 'Cancelled').toList();
    final st = '${rec[def.statusField] ?? ''}';
    final cancelled = st == 'Cancelled';
    final idx = cancelled ? 0 : opts.indexOf(st);
    final app = AppScope.of(context);
    final canEdit = app.can(entityKey, Act.edit);
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionTitle(title,
            trailing: canEdit && !cancelled && idx >= 0 && idx < opts.length - 1
                ? ElevatedButton.icon(
                    onPressed: () async {
                      try {
                        await app.repo.updateField(entityKey, '${rec['id']}', def.statusField!, opts[idx + 1]);
                        if (context.mounted) showMessage(context, 'Status → ${opts[idx + 1]}');
                      } catch (e) {
                        if (context.mounted) showMessage(context, '$e', error: true);
                      }
                    },
                    icon: const Icon(Icons.skip_next_rounded, size: 18),
                    label: Text(opts[idx + 1]),
                  )
                : null),
        StageStepper(stages: opts, current: idx < 0 ? 0 : idx, cancelled: cancelled),
        if (cancelled) const InfoBanner('This procedure is cancelled.', color: AppColors.danger),
      ]),
    );
  }
}

// ───────────────────────── Consent ─────────────────────────
class ConsentPanel extends StatelessWidget {
  final Rec consent;
  const ConsentPanel({super.key, required this.consent});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final canEdit = app.can('consents', Act.edit);
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const InfoBanner(
          'FICTIONAL DEMO CONSENT – this record is not a legally valid statutory consent document.',
          icon: Icons.gavel_outlined,
          color: AppColors.gold,
        ),
        const SizedBox(height: 12),
        Row(children: [
          const Icon(Icons.picture_as_pdf_outlined, color: AppColors.rose),
          const SizedBox(width: 8),
          Expanded(
            child: Text('${consent['document'] ?? ''}'.isEmpty ? 'No document uploaded' : '${consent['document']}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          if (canEdit)
            OutlinedButton.icon(
              onPressed: () async {
                final today = isoDate(DateTime.now());
                final r = Map<String, dynamic>.from(consent);
                r['document'] = 'DEMO_${consent['id']}_signed_$today.pdf (simulated upload)';
                r['status'] = 'Signed';
                r['signedDate'] = today;
                r['history'] = '${consent['history'] ?? ''}\n$today – simulated document upload & marked Signed'.trim();
                try {
                  await app.repo.save('consents', r);
                  if (context.mounted) showMessage(context, 'Simulated upload recorded');
                } catch (e) {
                  if (context.mounted) showMessage(context, '$e', error: true);
                }
              },
              icon: const Icon(Icons.upload_file_outlined, size: 18),
              label: const Text('Simulate upload'),
            ),
        ]),
      ]),
    );
  }
}

// ───────────────────────── Appointment actions ─────────────────────────
class AppointmentActions extends StatelessWidget {
  final Rec appt;
  const AppointmentActions({super.key, required this.appt});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (!app.can('appointments', Act.edit)) return const SizedBox.shrink();
    final st = '${appt['status']}';
    final closed = st == 'Cancelled' || st == 'Completed' || st == 'No Show';
    Future<void> set(Map<String, dynamic> changes, String msg) async {
      try {
        await app.repo.save('appointments', {...appt, ...changes});
        if (context.mounted) showMessage(context, msg);
      } catch (e) {
        if (context.mounted) showMessage(context, '$e', error: true);
      }
    }

    return GlassCard(
      child: Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
        const Text('Quick actions', style: TextStyle(fontWeight: FontWeight.w700)),
        if (!closed && st != 'Checked In')
          OutlinedButton.icon(
            onPressed: () => set({'status': 'Checked In'}, 'Checked in'),
            icon: const Icon(Icons.how_to_reg_outlined, size: 18),
            label: const Text('Check in'),
          ),
        if (!closed)
          OutlinedButton.icon(
            onPressed: () => set({'status': 'Completed'}, 'Marked completed'),
            icon: const Icon(Icons.done_all, size: 18),
            label: const Text('Complete'),
          ),
        if (!closed)
          OutlinedButton.icon(
            onPressed: () async {
              final cur = DateTime.tryParse('${appt['date']}') ?? DateTime.now();
              final d = await showDatePicker(
                  context: context, initialDate: cur, firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (d == null || !context.mounted) return;
              final parts = '${appt['time']}'.split(':');
              final t = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(hour: int.tryParse(parts.first) ?? 9, minute: int.tryParse(parts.last) ?? 0),
              );
              if (t == null) return;
              await set({
                'date': isoDate(d),
                'time': '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
                'status': 'Rescheduled',
              }, 'Rescheduled to ${fmtDate(isoDate(d))}');
            },
            icon: const Icon(Icons.event_repeat, size: 18),
            label: const Text('Reschedule'),
          ),
        if (!closed)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () async {
              final ok = await confirm(context, 'Cancel appointment?', 'Cancel ${appt['id']}?', ok: 'Cancel appointment', danger: true);
              if (ok) await set({'status': 'Cancelled'}, 'Appointment cancelled');
            },
            icon: const Icon(Icons.event_busy, size: 18),
            label: const Text('Cancel'),
          ),
        if (closed) Text('This appointment is $st.', style: const TextStyle(color: AppColors.muted)),
      ]),
    );
  }
}

// ───────────────────────── Cryobank location ─────────────────────────
class CryoLocationPanel extends StatelessWidget {
  final Rec rec;
  const CryoLocationPanel({super.key, required this.rec});
  @override
  Widget build(BuildContext context) {
    final parts = [
      ('Tank', rec['tank']),
      ('Canister', rec['canister']),
      ('Goblet', rec['goblet']),
      ('Cane', rec['cane']),
      ('Straw / Vial', rec['straw']),
    ];
    final renewal = DateTime.tryParse('${rec['renewalDate']}');
    final days = renewal?.difference(DateTime.now()).inDays;
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SectionTitle('Storage location'),
        Wrap(crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 8, children: [
          for (var i = 0; i < parts.length; i++) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  Color.lerp(AppColors.teal, AppColors.lavender, i / 4)!.withOpacity(.18),
                  Colors.white,
                ]),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Color.lerp(AppColors.teal, AppColors.lavender, i / 4)!.withOpacity(.4)),
              ),
              child: Column(children: [
                Text(parts[i].$1, style: const TextStyle(fontSize: 10.5, color: AppColors.muted)),
                Text('${parts[i].$2 ?? '—'}', style: const TextStyle(fontWeight: FontWeight.w800)),
              ]),
            ),
            if (i < parts.length - 1) const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ]),
        if (days != null && days < 30) ...[
          const SizedBox(height: 12),
          InfoBanner(
            days < 0 ? 'Storage renewal overdue by ${-days} days' : 'Storage renewal due in $days days',
            icon: Icons.notification_important_outlined,
            color: days < 0 ? AppColors.danger : AppColors.warn,
          ),
        ],
      ]),
    );
  }
}

// ───────────────────────── Invoice ─────────────────────────
class InvoicePanel extends StatelessWidget {
  final Rec invoice;
  const InvoicePanel({super.key, required this.invoice});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final total = (invoice['total'] ?? 0) as num;
    final paid = (invoice['paid'] ?? 0) as num;
    final due = total - paid;
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionTitle('Invoice summary',
            trailing: Wrap(spacing: 8, children: [
              if (app.can('invoices', Act.edit) && due > 0)
                ElevatedButton.icon(
                  onPressed: () => _recordPayment(context, due),
                  icon: const Icon(Icons.payments_outlined, size: 18),
                  label: const Text('Record payment'),
                ),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(fadeRoute(InvoicePrintPreview(invoiceId: '${invoice['id']}'))),
                icon: const Icon(Icons.print_outlined, size: 18),
                label: const Text('Print preview'),
              ),
            ])),
        ResponsiveGrid(minTileWidth: 180, children: [
          StatCard3D(label: 'Net total', value: total, icon: Icons.receipt_long_outlined, color: AppColors.plum, rupee: true),
          StatCard3D(label: 'Paid', value: paid, icon: Icons.check_circle_outline, color: AppColors.teal, rupee: true),
          StatCard3D(label: 'Balance due', value: due < 0 ? 0 : due, icon: Icons.pending_actions_outlined,
              color: due > 0 ? AppColors.warn : AppColors.teal, rupee: true),
        ]),
        const SizedBox(height: 8),
        const Text('Payments are simulated – no payment gateway is connected.',
            style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
      ]),
    );
  }

  Future<void> _recordPayment(BuildContext context, num due) async {
    final ctl = TextEditingController(text: '$due');
    final key = GlobalKey<FormState>();
    final amount = await showDialog<int>(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Record payment (simulated)'),
        content: Form(
          key: key,
          child: TextFormField(
            controller: ctl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: 'Amount (₹)', helperText: 'Balance due ${inr(due)}'),
            validator: (v) {
              final n = int.tryParse((v ?? '').trim());
              if (n == null || n <= 0) return 'Enter a positive whole amount';
              if (n > due) return 'Cannot exceed balance due';
              return null;
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (key.currentState!.validate()) Navigator.pop(c, int.parse(ctl.text.trim()));
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctl.dispose();
    if (amount == null || !context.mounted) return;
    try {
      final paid = ((invoice['paid'] ?? 0) as num).toInt() + amount;
      await AppScope.read(context).repo.updateField('invoices', '${invoice['id']}', 'paid', paid);
      if (context.mounted) showMessage(context, 'Payment of ${inr(amount)} recorded');
    } catch (e) {
      if (context.mounted) showMessage(context, '$e', error: true);
    }
  }
}

class InvoicePrintPreview extends StatelessWidget {
  final String invoiceId;
  const InvoicePrintPreview({super.key, required this.invoiceId});

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context).repo;
    final inv = repo.get('invoices', invoiceId);
    if (inv == null) return const Scaffold(body: Center(child: Text('Invoice not found')));
    final couple = repo.get('couples', '${inv['coupleId']}');
    final def = entity('invoices');
    final lines = [
      for (final k in invoiceChargeKeys)
        if (((inv[k] ?? 0) as num) > 0) (def.field(k)!.label, (inv[k] as num)),
    ];
    final pkg = inv['packageId'] == null ? null : repo.refTitle('packages', '${inv['packageId']}');
    const ts = TextStyle(fontSize: 12.5, color: Colors.black87);
    return Scaffold(
      backgroundColor: const Color(0xFFE9E5EC),
      appBar: AppBar(
        title: Text('Print preview · $invoiceId'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton.icon(
              onPressed: () {
                if (canPrintPage) {
                  printPage();
                } else {
                  showMessage(context,
                      'Printing opens the browser print dialog on Flutter Web. On Android, use this preview or a screenshot.');
                }
              },
              icon: const Icon(Icons.print, size: 18),
              label: const Text('Print'),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Container(
            width: 760,
            padding: const EdgeInsets.all(36),
            decoration: BoxDecoration(color: Colors.white, boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(.12), blurRadius: 24, offset: const Offset(0, 10)),
            ]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('IVF CARE Fertility Centre', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.plum)),
                    Text('Fictional demo clinic · Baner Road, Pune, Maharashtra', style: ts),
                    Text('GSTIN: DEMO-NOT-VALID', style: ts),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  const Text('TAX INVOICE (DEMO)', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1)),
                  Text('Invoice # $invoiceId', style: ts),
                  Text('Date: ${fmtDate(inv['date'])}', style: ts),
                  const SizedBox(height: 6),
                  StatusChip('${inv['status']}', dense: true),
                ]),
              ]),
              const Divider(height: 36),
              Text('Billed to', style: ts.copyWith(color: Colors.black54)),
              Text(couple == null ? '${inv['coupleId']}' : '${couple['femaleName']} & ${couple['maleName']}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              Text('Couple ID ${inv['coupleId']}${couple?['city'] != null ? ' · ${couple!['city']}, Maharashtra' : ''}', style: ts),
              if (pkg != null) Text('Package: $pkg', style: ts),
              const SizedBox(height: 20),
              Table(
                columnWidths: const {0: FlexColumnWidth(4), 1: FlexColumnWidth(2)},
                border: TableBorder(horizontalInside: BorderSide(color: Colors.grey.shade300)),
                children: [
                  TableRow(
                    decoration: const BoxDecoration(color: Color(0xFFF4EFF7)),
                    children: [
                      Padding(padding: const EdgeInsets.all(10), child: Text('Description', style: ts.copyWith(fontWeight: FontWeight.w700))),
                      Padding(
                          padding: const EdgeInsets.all(10),
                          child: Text('Amount', textAlign: TextAlign.right, style: ts.copyWith(fontWeight: FontWeight.w700))),
                    ],
                  ),
                  for (final l in lines)
                    TableRow(children: [
                      Padding(padding: const EdgeInsets.all(10), child: Text(l.$1, style: ts)),
                      Padding(padding: const EdgeInsets.all(10), child: Text(inr(l.$2), textAlign: TextAlign.right, style: ts)),
                    ]),
                ],
              ),
              const SizedBox(height: 14),
              _tot('Discount', '- ${inr(inv['discount'] ?? 0)}', ts),
              _tot('Net total', inr(inv['total'] ?? 0), ts.copyWith(fontWeight: FontWeight.w800, fontSize: 14)),
              _tot('Amount paid', inr(inv['paid'] ?? 0), ts),
              _tot('Balance due', inr(((inv['total'] ?? 0) as num) - ((inv['paid'] ?? 0) as num)),
                  ts.copyWith(fontWeight: FontWeight.w800, color: AppColors.danger)),
              _tot('Payment mode', '${inv['paymentMode'] ?? '—'}', ts),
              const Divider(height: 36),
              const Text(
                'DEMO DOCUMENT – generated by the IVF CARE dummy demonstration application with fictional data. '
                'Not a valid tax invoice or receipt. No payment gateway was used.',
                style: TextStyle(fontSize: 10.5, color: Colors.black54),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _tot(String a, String b, TextStyle s) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          const Spacer(flex: 3),
          Expanded(flex: 2, child: Text(a, style: s)),
          Expanded(flex: 2, child: Text(b, textAlign: TextAlign.right, style: s)),
        ]),
      );
}

// ───────────────────────── Previous cycle comparison ─────────────────────────
class CycleComparisonPanel extends StatelessWidget {
  final String coupleId;
  const CycleComparisonPanel({super.key, required this.coupleId});
  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context).repo;
    final cycles = repo.where('cycles', 'coupleId', coupleId)
      ..sort((a, b) => '${a['startDate']}'.compareTo('${b['startDate']}'));
    String opuVal(String cid, String k) {
      final o = repo.where('opu', 'cycleId', cid);
      return o.isEmpty || o.first[k] == null ? '—' : '${o.first[k]}';
    }

    String beta(String cid) {
      final t = repo.where('transfers', 'cycleId', cid).map((x) => x['id']).toSet();
      final p = repo.listOrEmpty('pregnancy').where((x) => t.contains(x['transferId'])).toList()
        ..sort((a, b) => '${b['betaDate']}'.compareTo('${a['betaDate']}'));
      return p.isEmpty ? '—' : '${p.first['betaStatus']}';
    }

    String outcome(String cid) {
      final o = repo.where('outcomes', 'cycleId', cid);
      return o.isEmpty ? '—' : '${o.first['outcome']}';
    }

    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SectionTitle('Previous cycle comparison'),
        const InfoBanner(
          'Side-by-side view of recorded data only. Doctor-entered notes drive re-attempt planning – '
          'no automated protocol prescription or treatment decision is made by this demo.',
          icon: Icons.health_and_safety_outlined,
        ),
        const SizedBox(height: 10),
        if (cycles.isEmpty)
          const Text('No cycles recorded for this couple.', style: TextStyle(color: AppColors.muted))
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              showCheckboxColumn: false,
              headingRowHeight: 38,
              columnSpacing: 22,
              columns: const [
                DataColumn(label: Text('Cycle')),
                DataColumn(label: Text('Type / protocol')),
                DataColumn(label: Text('Start')),
                DataColumn(label: Text('Oocytes')),
                DataColumn(label: Text('MII')),
                DataColumn(label: Text('Embryos')),
                DataColumn(label: Text('Transfers')),
                DataColumn(label: Text('Beta hCG')),
                DataColumn(label: Text('Recorded outcome')),
              ],
              rows: [
                for (final c in cycles)
                  DataRow(
                    onSelectChanged: (_) => openRecord(context, 'cycles', '${c['id']}'),
                    cells: [
                      DataCell(Text('${c['id']}', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.plum))),
                      DataCell(Text('${c['cycleType']} · ${c['protocol'] ?? ''}')),
                      DataCell(Text(fmtDate(c['startDate']))),
                      DataCell(Text(opuVal('${c['id']}', 'retrieved'))),
                      DataCell(Text(opuVal('${c['id']}', 'mature'))),
                      DataCell(Text('${repo.where('embryos', 'cycleId', c['id']).length}')),
                      DataCell(Text('${repo.where('transfers', 'cycleId', c['id']).length}')),
                      DataCell(StatusChip(beta('${c['id']}'), dense: true)),
                      DataCell(Text(outcome('${c['id']}'))),
                    ],
                  ),
              ],
            ),
          ),
      ]),
    );
  }
}
