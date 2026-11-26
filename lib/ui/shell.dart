import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../auth/roles.dart';
import 'nav.dart';
import 'theme.dart';
import 'widgets.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _scaffold = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final visible = visibleModules(app.repo);
    final wide = MediaQuery.of(context).size.width >= 1100;
    return ValueListenableBuilder<String>(
      valueListenable: Nav.current,
      builder: (context, key, _) {
        // Never show a module the role cannot access – fall back to the dashboard.
        final mod = visible.firstWhere((m) => m.key == key, orElse: () => visible.first);
        final sidebar = _Sidebar(modules: visible, current: mod.key, onSelect: (k) {
          Nav.go(k);
          if (!wide) _scaffold.currentState?.closeDrawer();
        });
        return Scaffold(
          key: _scaffold,
          drawer: wide ? null : Drawer(width: 290, child: sidebar),
          body: Row(children: [
            if (wide) SizedBox(width: 270, child: sidebar),
            Expanded(
              child: PageBackground(
                child: Column(children: [
                  _TopBar(
                    title: mod.label,
                    showMenu: !wide,
                    onMenu: () => _scaffold.currentState?.openDrawer(),
                  ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      switchInCurve: Curves.easeOutCubic,
                      transitionBuilder: (child, a) => FadeTransition(
                        opacity: a,
                        child: SlideTransition(
                          position: Tween(begin: const Offset(.015, 0), end: Offset.zero).animate(a),
                          child: child,
                        ),
                      ),
                      child: KeyedSubtree(key: ValueKey(mod.key), child: mod.builder()),
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  final String title;
  final bool showMenu;
  final VoidCallback onMenu;
  const _TopBar({required this.title, required this.showMenu, required this.onMenu});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final user = app.user!;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: EdgeInsets.fromLTRB(showMenu ? 6 : 20, MediaQuery.of(context).padding.top + 8, 14, 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(.65),
            border: const Border(bottom: BorderSide(color: Color(0xFFEDE6F1))),
          ),
          child: Row(children: [
            if (showMenu) IconButton(onPressed: onMenu, icon: const Icon(Icons.menu_rounded)),
            Expanded(
              child: Text(title,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.ink)),
            ),
            if (isMedium(context)) ...[
              const DemoBadge(text: 'DUMMY DEMO'),
              const SizedBox(width: 12),
            ],
            PopupMenuButton<String>(
              tooltip: 'Account',
              offset: const Offset(0, 48),
              onSelected: (v) async {
                if (v == 'logout') {
                  final ok = await confirm(context, 'Log out?', 'End this demo session for ${user.username}?', ok: 'Log out');
                  if (ok && context.mounted) {
                    Nav.go('dashboard'); // next login starts on the dashboard
                    await AppScope.read(context).auth.logout();
                  }
                }
                if (v == 'about' && context.mounted) _about(context);
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  enabled: false,
                  child: Text('${user.displayName}\n${user.role.label} · ${user.username}',
                      style: const TextStyle(fontSize: 12.5, color: AppColors.ink)),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(value: 'about', child: ListTile(dense: true, leading: Icon(Icons.info_outline), title: Text('About this demo'))),
                const PopupMenuItem(value: 'logout', child: ListTile(dense: true, leading: Icon(Icons.logout), title: Text('Log out'))),
              ],
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.plum,
                  child: Text(user.displayName.substring(0, 1),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                ),
                if (isMedium(context)) ...[
                  const SizedBox(width: 8),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(user.displayName, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    Text(user.role.label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                  ]),
                ],
                const Icon(Icons.expand_more, size: 18),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  void _about(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('IVF CARE – Dummy Demo'),
        content: const Text(
          'Fertility & Embryology Management ERP – client presentation demo.\n\n'
          '• All patients, embryos, lab observations, results and amounts are FICTIONAL.\n'
          '• Not a medical device; no diagnosis, dosing or treatment recommendations are generated.\n'
          '• Data is stored locally on this device/browser only.\n'
          '• Consent forms and invoices are demo documents without legal validity.',
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Close'))],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  final List<ModuleDef> modules;
  final String current;
  final ValueChanged<String> onSelect;
  const _Sidebar({required this.modules, required this.current, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<ModuleDef>>{};
    for (final m in modules) {
      groups.putIfAbsent(m.group, () => []).add(m);
    }
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.heroGradient),
      child: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(colors: [Colors.white, AppColors.rose, AppColors.lavender], center: Alignment(-.3, -.4)),
                  boxShadow: [BoxShadow(color: AppColors.rose.withOpacity(.5), blurRadius: 16)],
                ),
                child: const Icon(Icons.spa_outlined, color: AppColors.plum),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('IVF CARE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 19, letterSpacing: 2)),
                  Text('Fertility & Embryology ERP', style: TextStyle(color: AppColors.gold, fontSize: 11)),
                ]),
              ),
            ]),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(12, 4, 12, 16), children: [
              for (final g in groups.entries) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 14, 10, 6),
                  child: Text(g.key.toUpperCase(),
                      style: TextStyle(color: Colors.white.withOpacity(.45), fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                ),
                for (final m in g.value) _item(m),
              ],
            ]),
          ),
          Container(
            margin: const EdgeInsets.all(14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.gold.withOpacity(.35)),
            ),
            child: const Text('DEMO DATA · fictional records only · not for clinical use',
                style: TextStyle(color: Colors.white70, fontSize: 11)),
          ),
        ]),
      ),
    );
  }

  Widget _item(ModuleDef m) {
    final sel = m.key == current;
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => onSelect(m.key),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: sel
                  ? LinearGradient(colors: [Colors.white.withOpacity(.22), Colors.white.withOpacity(.06)])
                  : null,
              border: Border.all(color: sel ? Colors.white.withOpacity(.25) : Colors.transparent),
            ),
            child: Row(children: [
              Icon(iconFor(m.icon), size: 19, color: sel ? AppColors.gold : Colors.white.withOpacity(.75)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(m.label,
                    style: TextStyle(
                        color: Colors.white.withOpacity(sel ? 1 : .82),
                        fontSize: 13.5,
                        fontWeight: sel ? FontWeight.w700 : FontWeight.w500)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
