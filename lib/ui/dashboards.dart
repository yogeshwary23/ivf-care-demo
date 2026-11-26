import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../auth/roles.dart';
import '../data/entities.dart';
import '../data/repository.dart';
import '../data/schema.dart';
import 'charts.dart';
import 'extras.dart';
import 'modules.dart' show countBy;
import 'nav.dart';
import 'theme.dart';
import 'widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    switch (app.role) {
      case Role.admin:
        return const _AdminDashboard();
      case Role.patient:
        return const _PatientDashboard();
      default:
        return _RoleDashboard(role: app.role);
    }
  }
}

// ───────────────────────── shared helpers ─────────────────────────
Widget _welcome(BuildContext context, String subtitle) {
  final app = AppScope.of(context);
  final h = DateTime.now().hour;
  final greet = h < 12 ? 'Good morning' : (h < 17 ? 'Good afternoon' : 'Good evening');
  return Entrance(
    child: GlassCard(
      gradient: AppColors.heroGradient,
      padding: const EdgeInsets.all(22),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$greet, ${app.user?.displayName ?? ''}',
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(subtitle, style: TextStyle(color: Colors.white.withOpacity(.8), fontSize: 13)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 6, children: [
              DemoBadge(text: '${app.role.label.toUpperCase()} VIEW'),
              DemoBadge(text: fmtDate(isoDate(DateTime.now())).toUpperCase()),
            ]),
          ]),
        ),
        if (isMedium(context)) const Icon(Icons.auto_awesome, color: AppColors.gold, size: 54),
      ]),
    ),
  );
}

List<Rec> _upcoming(Repository repo, {int days = 7}) {
  final today = isoDate(DateTime.now());
  final until = isoDate(DateTime.now().add(Duration(days: days)));
  final rows = repo
      .listOrEmpty('appointments')
      .where((a) => '${a['date']}'.compareTo(today) >= 0 && '${a['date']}'.compareTo(until) <= 0)
      .where((a) => a['status'] != 'Cancelled')
      .toList()
    ..sort((a, b) => '${a['date']} ${a['time']}'.compareTo('${b['date']} ${b['time']}'));
  return rows;
}

Widget _upcomingCard(BuildContext context, {int max = 8}) {
  final repo = AppScope.of(context).repo;
  final rows = _upcoming(repo);
  return GlassCard(
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle('Upcoming appointments (7 days)',
          trailing: TextButton(onPressed: () => Nav.go('appointments'), child: const Text('Calendar'))),
      if (rows.isEmpty) const Text('Nothing scheduled.', style: TextStyle(color: AppColors.muted)),
      for (final a in rows.take(max))
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Container(
            width: 48,
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(color: AppColors.lavender.withOpacity(.13), borderRadius: BorderRadius.circular(10)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(fmtDate(a['date']).substring(0, 6), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
              Text('${a['time']}', style: const TextStyle(fontSize: 11, color: AppColors.plum, fontWeight: FontWeight.w800)),
            ]),
          ),
          title: Text('${a['type']} · ${repo.refTitle('couples', '${a['coupleId']}')}', style: const TextStyle(fontSize: 13)),
          subtitle: Text(repo.refTitle('staff', '${a['doctorId']}'), style: const TextStyle(fontSize: 11.5)),
          trailing: StatusChip('${a['status']}', dense: true),
          onTap: () => openRecord(context, 'appointments', '${a['id']}'),
        ),
    ]),
  );
}

List<(String, int, String, IconData)> _tasks(Repository repo) {
  final out = <(String, int, String, IconData)>[];
  void add(String entityKey, bool Function(Rec) test, String label, String nav, IconData icon) {
    final n = repo.listOrEmpty(entityKey).where(test).length;
    if (n > 0) out.add((label, n, nav, icon));
  }

  final now = DateTime.now();
  add('consents', (r) => r['status'] == 'Pending', 'consents awaiting signature', 'consents', Icons.assignment_late_outlined);
  add('invoices', (r) => r['status'] != 'Paid', 'invoices with pending payment', 'invoices', Icons.payments_outlined);
  add('cryobank', (r) {
    final d = DateTime.tryParse('${r['renewalDate']}');
    return r['status'] == 'Stored' && d != null && d.difference(now).inDays < 30;
  }, 'cryo storage renewals due', 'cryobank', Icons.ac_unit_rounded);
  add('pregnancy', (r) => r['betaStatus'] == 'Awaiting Test' || r['betaStatus'] == 'Follow-up Required',
      'beta hCG tests awaiting / follow-up', 'pregnancy', Icons.pregnant_woman);
  add('opu', (r) => r['status'] == 'Scheduled', 'OPU procedures scheduled', 'opu', Icons.vaccines_outlined);
  add('embryos', (r) => r['status'] == 'In Culture', 'embryos in culture to assess', 'embryology', Icons.bubble_chart_outlined);
  add('enquiries', (r) => r['status'] == 'New', 'new enquiries to contact', 'enquiries', Icons.contact_phone_outlined);
  add('consultations', (r) => r['status'] == 'Follow-up Due', 'consultations with follow-up due', 'consultations',
      Icons.medical_information_outlined);
  add('semen', (r) => r['status'] == 'Received' || r['status'] == 'Processing', 'semen samples to process', 'semen',
      Icons.water_drop_outlined);
  add('femaleInvestigations', (r) => r['status'] == 'In Lab' || r['status'] == 'Sample Collected',
      'female investigations pending report', 'femaleInvestigations', Icons.female);
  add('icsi', (r) => r['status'] == 'Registered', 'ICSI cases registered', 'icsi', Icons.colorize_outlined);
  return out;
}

Widget _tasksCard(BuildContext context) {
  final tasks = _tasks(AppScope.of(context).repo);
  return GlassCard(
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SectionTitle('Pending tasks'),
      if (tasks.isEmpty) const Text('All caught up 🎉', style: TextStyle(color: AppColors.muted)),
      for (final t in tasks)
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            radius: 17,
            backgroundColor: AppColors.rose.withOpacity(.15),
            child: Icon(t.$4, size: 17, color: AppColors.plum),
          ),
          title: Text('${t.$2} ${t.$1}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          trailing: const Icon(Icons.chevron_right, size: 18),
          onTap: () => Nav.go(t.$3),
        ),
    ]),
  );
}

Widget _activityCard(BuildContext context) {
  final act = AppScope.of(context).repo.activity;
  return GlassCard(
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SectionTitle('Recent activities'),
      for (final a in act.take(8))
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(iconFor('${a['icon']}'), color: AppColors.lavender, size: 20),
          title: Text('${a['text']}', style: const TextStyle(fontSize: 12.5)),
          subtitle: Text('${a['at']}'.replaceAll('T', ' · '), style: const TextStyle(fontSize: 11)),
        ),
    ]),
  );
}

Widget _chart(String title, Widget chart) => GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [SectionTitle(title), chart]),
    );

/// Lays out cards in a responsive 2/3-column grid.
class _Grid extends StatelessWidget {
  final List<Widget> children;
  final double min;
  const _Grid(this.children, {this.min = 420});
  @override
  Widget build(BuildContext context) => ResponsiveGrid(minTileWidth: min, children: children);
}

List<DateTime> _last6Months() {
  final n = DateTime.now();
  return [for (var i = 5; i >= 0; i--) DateTime(n.year, n.month - i)];
}

List<double> _perMonth(List<Rec> rows, String dateField, List<DateTime> months, [double Function(Rec)? value]) => [
      for (final m in months)
        rows.where((r) {
          final d = DateTime.tryParse('${r[dateField]}');
          return d != null && d.year == m.year && d.month == m.month;
        }).fold<double>(0, (a, r) => a + (value == null ? 1 : value(r))),
    ];

List<(String, double, Color)> _segments(Map<String, int> m) {
  var i = 0;
  return [for (final e in m.entries) (e.key, e.value.toDouble(), AppColors.accentCycle[i++ % AppColors.accentCycle.length])];
}

Widget _page(List<Widget> children) => ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      children: [for (var i = 0; i < children.length; i++) Padding(padding: const EdgeInsets.only(bottom: 16), child: Entrance(index: i, child: children[i]))],
    );

// ───────────────────────── Super admin ─────────────────────────
class _AdminDashboard extends StatelessWidget {
  const _AdminDashboard();
  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context).repo;
    final couples = repo.list('couples');
    final cycles = repo.list('cycles');
    final embryos = repo.list('embryos');
    final transfers = repo.list('transfers');
    final preg = repo.list('pregnancy');
    final inv = repo.list('invoices');
    final today = isoDate(DateTime.now());
    final months = _last6Months();
    final mLabels = [for (final m in months) monthName(m.month)];

    final kpis = <Widget>[
      StatCard3D(label: 'Total Registered Couples', value: 450, icon: Icons.people_alt_outlined, color: AppColors.plum,
          caption: 'Demo DB: ${couples.length} couple files', onTap: () => Nav.go('couples')),
      StatCard3D(label: 'Active IVF Cycles', value: 38, icon: Icons.autorenew_rounded, color: AppColors.lavender,
          caption: 'Demo DB: ${cycles.where((c) => c['status'] == 'Active').length} active', onTap: () => Nav.go('cycles')),
      StatCard3D(label: 'New Enquiries', value: 24, icon: Icons.contact_phone_outlined, color: AppColors.rose,
          caption: 'Demo DB: ${repo.list('enquiries').where((e) => e['status'] == 'New').length} new', onTap: () => Nav.go('enquiries')),
      StatCard3D(label: 'OPU Procedures', value: 12, icon: Icons.vaccines_outlined, color: AppColors.teal,
          caption: 'Demo DB: ${repo.list('opu').length} records', onTap: () => Nav.go('opu')),
      StatCard3D(label: 'Embryo Transfers', value: 18, icon: Icons.move_down_rounded, color: AppColors.gold,
          caption: 'Demo DB: ${transfers.length} records', onTap: () => Nav.go('transfers')),
      StatCard3D(label: 'Frozen Embryos', value: 125, icon: Icons.ac_unit_rounded, color: const Color(0xFF5AA9D6),
          caption: 'Demo DB: ${repo.list('cryobank').where((c) => c['sampleType'] == 'Embryo' && c['status'] == 'Stored').length} in cryobank',
          onTap: () => Nav.go('cryobank')),
      StatCard3D(label: 'Positive Beta hCG', value: 9, icon: Icons.pregnant_woman, color: AppColors.teal,
          caption: 'Demo DB: ${preg.where((p) => p['betaStatus'] == 'Positive').length} positive', onTap: () => Nav.go('pregnancy')),
      StatCard3D(label: "Today's Appointments", value: 16, icon: Icons.event_note_outlined, color: AppColors.lavender,
          caption: 'Demo DB: ${repo.list('appointments').where((a) => a['date'] == today).length} today', onTap: () => Nav.go('appointments')),
      StatCard3D(label: 'Pending Payments', value: 14, icon: Icons.payments_outlined, color: AppColors.warn,
          caption: 'Demo DB: ${inv.where((i) => i['status'] != 'Paid').length} invoices', onTap: () => Nav.go('invoices')),
      StatCard3D(label: 'Monthly Revenue', value: 1850000, rupee: true, icon: Icons.trending_up_rounded, color: AppColors.plum,
          caption: 'Illustrative figure', onTap: () => Nav.go('invoices')),
    ];

    return _page([
      _welcome(context, 'Clinic command centre – IVF CARE Fertility & Embryology ERP'),
      const InfoBanner(
          'DEMO DATA · Headline KPI values are illustrative clinic-wide figures. Each card\'s caption counts the records '
          'actually stored in this local demo database. Tap a card to open the module.'),
      ResponsiveGrid(minTileWidth: 235, children: kpis),
      _Grid([
        _chart('Patient registration analytics (couples / month)', BarChart(labels: mLabels, series: [
          ChartSeries('Registrations', AppColors.lavender, _perMonth(couples, 'regDate', months)),
        ])),
        _chart('Revenue analytics – collections (₹)', LineChart(labels: mLabels, series: [
          ChartSeries('Billed', AppColors.lavender, _perMonth(inv, 'date', months, (r) => ((r['total'] ?? 0) as num).toDouble())),
          ChartSeries('Collected', AppColors.teal, _perMonth(inv, 'date', months, (r) => ((r['paid'] ?? 0) as num).toDouble())),
        ])),
        _chart('IVF cycle analytics (by type)', DonutChart(centerLabel: 'cycles', segments: _segments(countBy(cycles, 'cycleType')))),
        _chart('Embryology statistics (embryo status)', BarChart(
          labels: countBy(embryos, 'status').keys.toList(),
          series: [ChartSeries('Embryos', AppColors.rose, countBy(embryos, 'status').values.map((v) => v.toDouble()).toList())],
        )),
        _chart('Embryo transfer analytics', DonutChart(centerLabel: 'transfers', segments: _segments(countBy(transfers, 'type')))),
        _chart('Pregnancy outcome analytics (beta hCG)', DonutChart(centerLabel: 'tests', segments: _segments(countBy(preg, 'betaStatus')))),
      ]),
      _Grid([_activityCard(context), _upcomingCard(context), _tasksCard(context)], min: 340),
    ]);
  }
}

// ───────────────────────── Staff role dashboards ─────────────────────────
class _Metric {
  final String label;
  final IconData icon;
  final Color color;
  final num Function(Repository r) value;
  final String nav;
  final bool rupee;
  const _Metric(this.label, this.icon, this.color, this.value, this.nav, {this.rupee = false});
}

int _cnt(Repository r, String e, bool Function(Rec) t) => r.listOrEmpty(e).where(t).length;

final Map<String, _Metric> _metrics = {
  'couples': _Metric('Registered couples', Icons.people_alt_outlined, AppColors.plum, (r) => r.listOrEmpty('couples').length, 'couples'),
  'activeCycles': _Metric('Active IVF cycles', Icons.autorenew_rounded, AppColors.lavender,
      (r) => _cnt(r, 'cycles', (x) => x['status'] == 'Active'), 'cycles'),
  'todayAppts': _Metric("Today's appointments", Icons.event_note_outlined, AppColors.rose,
      (r) => _cnt(r, 'appointments', (x) => x['date'] == isoDate(DateTime.now())), 'appointments'),
  'awaitingBeta': _Metric('Beta hCG awaiting', Icons.pregnant_woman, AppColors.gold,
      (r) => _cnt(r, 'pregnancy', (x) => x['betaStatus'] == 'Awaiting Test'), 'pregnancy'),
  'scheduledOpu': _Metric('OPU scheduled', Icons.vaccines_outlined, AppColors.teal,
      (r) => _cnt(r, 'opu', (x) => x['status'] == 'Scheduled'), 'opu'),
  'mii': _Metric('MII oocytes', Icons.circle_outlined, AppColors.lavender,
      (r) => _cnt(r, 'oocytes', (x) => x['maturity'] == 'MII'), 'oocytes'),
  'inCulture': _Metric('Embryos in culture', Icons.bubble_chart_outlined, AppColors.rose,
      (r) => _cnt(r, 'embryos', (x) => x['status'] == 'In Culture'), 'embryology'),
  'vitrified': _Metric('Vitrified embryos', Icons.ac_unit_rounded, AppColors.teal,
      (r) => _cnt(r, 'embryos', (x) => x['status'] == 'Vitrified'), 'cryobank'),
  'cryoAlerts': _Metric('Cryo renewal alerts', Icons.notification_important_outlined, AppColors.danger, (r) => _cnt(r, 'cryobank', (x) {
        final d = DateTime.tryParse('${x['renewalDate']}');
        return x['status'] == 'Stored' && d != null && d.difference(DateTime.now()).inDays < 30;
      }), 'cryobank'),
  'semenTotal': _Metric('Semen samples', Icons.water_drop_outlined, AppColors.teal, (r) => r.listOrEmpty('semen').length, 'semen'),
  'semenPending': _Metric('Samples to process', Icons.hourglass_top_rounded, AppColors.warn,
      (r) => _cnt(r, 'semen', (x) => x['status'] == 'Received' || x['status'] == 'Processing'), 'semen'),
  'semenFrozen': _Metric('Cryopreserved semen', Icons.ac_unit_rounded, AppColors.lavender,
      (r) => _cnt(r, 'cryobank', (x) => x['sampleType'] == 'Semen' && x['status'] == 'Stored'), 'cryobank'),
  'maleReports': _Metric('Male investigation reports', Icons.male, AppColors.plum,
      (r) => r.listOrEmpty('maleInvestigations').length, 'maleInvestigations'),
  'stimVisits': _Metric('Monitoring visits logged', Icons.monitor_heart_outlined, AppColors.lavender,
      (r) => r.listOrEmpty('stimulation').length, 'stimulation'),
  'enquiriesNew': _Metric('New enquiries', Icons.contact_phone_outlined, AppColors.rose,
      (r) => _cnt(r, 'enquiries', (x) => x['status'] == 'New'), 'enquiries'),
  'consentsPending': _Metric('Consents pending', Icons.assignment_late_outlined, AppColors.warn,
      (r) => _cnt(r, 'consents', (x) => x['status'] == 'Pending'), 'consents'),
  'investigationsPending': _Metric('Reports pending', Icons.biotech_outlined, AppColors.warn,
      (r) => _cnt(r, 'femaleInvestigations', (x) => x['status'] != 'Reviewed') +
          _cnt(r, 'maleInvestigations', (x) => x['status'] != 'Reviewed'), 'femaleInvestigations'),
  'pendingInvoices': _Metric('Unpaid / partial invoices', Icons.pending_actions_outlined, AppColors.warn,
      (r) => _cnt(r, 'invoices', (x) => x['status'] != 'Paid'), 'invoices'),
  'collected': _Metric('Collected (demo)', Icons.account_balance_wallet_outlined, AppColors.teal,
      (r) => r.listOrEmpty('invoices').fold<num>(0, (a, x) => a + ((x['paid'] ?? 0) as num)), 'invoices', rupee: true),
  'outstanding': _Metric('Outstanding (demo)', Icons.money_off_csred_outlined, AppColors.rose,
      (r) => r.listOrEmpty('invoices').fold<num>(0, (a, x) => a + ((x['total'] ?? 0) as num) - ((x['paid'] ?? 0) as num)),
      'invoices', rupee: true),
};

const Map<Role, List<String>> _roleMetrics = {
  Role.doctor: ['activeCycles', 'todayAppts', 'scheduledOpu', 'awaitingBeta'],
  Role.embryologist: ['mii', 'inCulture', 'vitrified', 'cryoAlerts'],
  Role.andrologist: ['semenTotal', 'semenPending', 'semenFrozen', 'maleReports'],
  Role.nurse: ['todayAppts', 'activeCycles', 'stimVisits', 'scheduledOpu'],
  Role.receptionist: ['enquiriesNew', 'todayAppts', 'couples', 'consentsPending'],
  Role.labTech: ['investigationsPending', 'semenPending', 'semenTotal', 'couples'],
  Role.accountant: ['collected', 'outstanding', 'pendingInvoices', 'couples'],
};

const Map<Role, String> _roleSubtitle = {
  Role.doctor: 'Couples, consultations, cycles, OPU, transfers & pregnancy follow-up',
  Role.embryologist: 'Oocytes, fertilization, ICSI, embryo culture & grading, cryobank',
  Role.andrologist: 'Semen analysis and sample management',
  Role.nurse: 'Patient monitoring, stimulation records and appointment support',
  Role.receptionist: 'Couple registration, enquiries and appointments',
  Role.labTech: 'Laboratory samples and reports',
  Role.accountant: 'Packages, invoices and payments',
};

class _RoleDashboard extends StatelessWidget {
  final Role role;
  const _RoleDashboard({required this.role});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final repo = app.repo;
    final keys = _roleMetrics[role] ?? const <String>[];
    final kpis = [
      for (final k in keys)
        StatCard3D(
          label: _metrics[k]!.label,
          value: _metrics[k]!.value(repo),
          icon: _metrics[k]!.icon,
          color: _metrics[k]!.color,
          rupee: _metrics[k]!.rupee,
          caption: 'Live demo records',
          onTap: () => Nav.go(_metrics[k]!.nav),
        ),
    ];
    final months = _last6Months();
    final mLabels = [for (final m in months) monthName(m.month)];
    final charts = <Widget>[];
    switch (role) {
      case Role.doctor:
      case Role.nurse:
        final cycles = repo.listOrEmpty('cycles').where((c) => c['status'] == 'Active').toList();
        final stageCounts = [for (final s in cycleStages) cycles.where((c) => c['stage'] == s).length.toDouble()];
        charts.add(_chart('Active cycles by stage', BarChart(
          labels: [for (var i = 0; i < cycleStages.length; i++) 'S${i + 1}'],
          series: [ChartSeries('Cycles', AppColors.lavender, stageCounts)],
        )));
        charts.add(_chart(role == Role.doctor ? 'Beta hCG results (sample)' : 'Appointments by type (next 7 days)',
            role == Role.doctor
                ? DonutChart(centerLabel: 'tests', segments: _segments(countBy(repo.listOrEmpty('pregnancy'), 'betaStatus')))
                : DonutChart(centerLabel: 'appointments', segments: _segments(countBy(_upcoming(repo), 'type')))));
        break;
      case Role.embryologist:
        final emb = repo.listOrEmpty('embryos');
        final g = countBy(emb.where((e) => '${e['grade']}'.length == 3).toList(), 'grade');
        final gk = g.keys.toList()..sort((a, b) => b.compareTo(a));
        charts.add(_chart('Blastocyst grades (sample)', BarChart(labels: gk, series: [
          ChartSeries('Embryos', AppColors.lavender, [for (final k in gk) g[k]!.toDouble()]),
        ])));
        charts.add(_chart('Embryo status', DonutChart(centerLabel: 'embryos', segments: _segments(countBy(emb, 'status')))));
        break;
      case Role.andrologist:
      case Role.labTech:
        final s = repo.listOrEmpty('semen');
        charts.add(_chart('Sample status', DonutChart(centerLabel: 'samples', segments: _segments(countBy(s, 'status')))));
        charts.add(_chart('Samples collected per month', BarChart(labels: mLabels, series: [
          ChartSeries('Samples', AppColors.teal, _perMonth(s, 'date', months)),
        ])));
        break;
      case Role.receptionist:
        charts.add(_chart('Enquiry sources', DonutChart(centerLabel: 'enquiries', segments: _segments(countBy(repo.listOrEmpty('enquiries'), 'source')))));
        charts.add(_chart('Couple registrations per month', BarChart(labels: mLabels, series: [
          ChartSeries('Couples', AppColors.lavender, _perMonth(repo.listOrEmpty('couples'), 'regDate', months)),
        ])));
        break;
      case Role.accountant:
        final inv = repo.listOrEmpty('invoices');
        charts.add(_chart('Revenue analytics (₹)', LineChart(labels: mLabels, series: [
          ChartSeries('Billed', AppColors.lavender, _perMonth(inv, 'date', months, (r) => ((r['total'] ?? 0) as num).toDouble())),
          ChartSeries('Collected', AppColors.teal, _perMonth(inv, 'date', months, (r) => ((r['paid'] ?? 0) as num).toDouble())),
        ])));
        charts.add(_chart('Invoice payment status', DonutChart(centerLabel: 'invoices', segments: _segments(countBy(inv, 'status')))));
        break;
      default:
        break;
    }
    final quick = visibleModules(repo).where((m) => m.key != 'dashboard').toList();
    return _page([
      _welcome(context, _roleSubtitle[role] ?? ''),
      ResponsiveGrid(minTileWidth: 235, children: kpis),
      if (charts.isNotEmpty) _Grid(charts),
      _Grid([
        if (app.can('appointments', Act.view)) _upcomingCard(context),
        _tasksCard(context),
        GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SectionTitle('Your modules'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final m in quick)
                ActionChip(
                  backgroundColor: Colors.white,
                  avatar: Icon(iconFor(m.icon), size: 16, color: AppColors.plum),
                  label: Text(m.label),
                  onPressed: () => Nav.go(m.key),
                ),
            ]),
          ]),
        ),
      ], min: 340),
    ]);
  }
}

// ───────────────────────── Patient ─────────────────────────
class _PatientDashboard extends StatelessWidget {
  const _PatientDashboard();
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final repo = app.repo;
    final cid = app.user?.coupleId;
    final couple = cid == null ? null : repo.get('couples', cid);
    if (couple == null) return const Center(child: EmptyState('Your couple profile could not be found.'));
    final cycles = repo.list('cycles')..sort((a, b) => '${b['startDate']}'.compareTo('${a['startDate']}'));
    final current = cycles.isEmpty ? null : cycles.first;
    final appts = _upcoming(repo, days: 60);
    final reports = [
      ...repo.list('femaleInvestigations').map((r) => ('femaleInvestigations', r)),
      ...repo.list('maleInvestigations').map((r) => ('maleInvestigations', r)),
    ]..sort((a, b) => '${b.$2['date']}'.compareTo('${a.$2['date']}'));
    final inv = repo.list('invoices');
    final due = inv.fold<num>(0, (a, x) => a + ((x['total'] ?? 0) as num) - ((x['paid'] ?? 0) as num));
    final preg = repo.list('pregnancy')..sort((a, b) => '${b['betaDate']}'.compareTo('${a['betaDate']}'));
    return _page([
      _welcome(context, 'Your treatment journey – ${couple['femaleName']} & ${couple['maleName']} (${couple['id']})'),
      ResponsiveGrid(minTileWidth: 235, children: [
        StatCard3D(label: 'Treatment status', value: cycles.length, suffix: ' cycle(s)', icon: Icons.favorite_border,
            color: AppColors.rose, caption: '${couple['treatmentStatus']}', onTap: () => Nav.go('couples')),
        StatCard3D(label: 'Upcoming appointments', value: appts.length, icon: Icons.event_note_outlined,
            color: AppColors.lavender, onTap: () => Nav.go('appointments')),
        StatCard3D(label: 'Reports available', value: reports.length, icon: Icons.description_outlined, color: AppColors.teal,
            onTap: () => Nav.go('femaleInvestigations')),
        StatCard3D(label: 'Balance due', value: due, rupee: true, icon: Icons.receipt_long_outlined, color: AppColors.gold,
            onTap: () => Nav.go('invoices')),
      ]),
      if (current != null)
        GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SectionTitle('Treatment progress · ${current['cycleType']} cycle ${current['id']}'),
            StageStepper(stages: cycleStages, current: cycleStages.indexOf('${current['stage']}').clamp(0, 8)),
            const SizedBox(height: 6),
            Text('Started ${fmtDate(current['startDate'])} · treating doctor ${repo.refTitle('staff', '${current['doctorId']}')}',
                style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
            if (preg.isNotEmpty) ...[
              const SizedBox(height: 10),
              InfoBanner('Latest beta hCG status: ${preg.first['betaStatus']} (${fmtDate(preg.first['betaDate'])}). '
                  'Please discuss all results with your doctor.'),
            ],
          ]),
        ),
      _Grid([
        _upcomingCard(context),
        GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SectionTitle('My reports'),
            for (final r in reports.take(6))
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(r.$1 == 'femaleInvestigations' ? Icons.female : Icons.male, color: AppColors.plum),
                title: Text('${entity(r.$1).singular} · ${r.$2['id']}', style: const TextStyle(fontSize: 13)),
                subtitle: Text(fmtDate(r.$2['date'])),
                trailing: StatusChip('${r.$2['status']}', dense: true),
                onTap: () => openRecord(context, r.$1, '${r.$2['id']}'),
              ),
          ]),
        ),
        GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SectionTitle('My couple profile'),
            Text('${couple['femaleName']} (${couple['femalePatientId']})', style: const TextStyle(fontWeight: FontWeight.w700)),
            Text('${couple['maleName']} (${couple['malePatientId']})', style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Registered ${fmtDate(couple['regDate'])} · ${couple['city'] ?? ''}', style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => openRecord(context, 'couples', '${couple['id']}'),
              icon: const Icon(Icons.timeline, size: 18),
              label: const Text('View profile & medical timeline'),
            ),
          ]),
        ),
      ], min: 340),
    ]);
  }
}
