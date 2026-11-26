import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'theme.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String fmtDate(dynamic iso) {
  final d = iso == null ? null : DateTime.tryParse('$iso');
  if (d == null) return iso == null || '$iso'.isEmpty ? '—' : '$iso';
  return '${d.day.toString().padLeft(2, '0')} ${_months[d.month - 1]} ${d.year}';
}

String monthName(int m) => _months[(m - 1) % 12];

bool isWide(BuildContext c) => MediaQuery.of(c).size.width >= 1000;
bool isMedium(BuildContext c) => MediaQuery.of(c).size.width >= 680;

/// Soft premium page background (static – cheap on low-end Android).
class PageBackground extends StatelessWidget {
  final Widget child;
  const PageBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.pageGradient),
      child: Stack(children: [
        Positioned(top: -120, right: -80, child: _orb(320, AppColors.lavender.withOpacity(.18))),
        Positioned(bottom: -140, left: -100, child: _orb(360, AppColors.rose.withOpacity(.16))),
        Positioned(top: 260, left: 200, child: _orb(180, AppColors.gold.withOpacity(.10))),
        Positioned.fill(child: child),
      ]),
    );
  }

  static Widget _orb(double s, Color c) => IgnorePointer(
        child: Container(
          width: s,
          height: s,
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [c, c.withOpacity(0)])),
        ),
      );
}

/// Glassmorphism panel with layered 3D shadow.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool blur;
  final Gradient? gradient;
  final VoidCallback? onTap;
  final double radius;
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.blur = false,
    this.gradient,
    this.onTap,
    this.radius = 22,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    Widget body = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: gradient ??
            LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white.withOpacity(.92), Colors.white.withOpacity(.70)],
            ),
        border: Border.all(color: Colors.white.withOpacity(.9), width: 1.2),
      ),
      child: child,
    );
    if (blur) {
      body = BackdropFilter(filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14), child: body);
    }
    body = ClipRRect(borderRadius: r, child: body);
    if (onTap != null) {
      body = Material(
        color: Colors.transparent,
        borderRadius: r,
        child: InkWell(borderRadius: r, onTap: onTap, child: body),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: r, boxShadow: [
        BoxShadow(color: AppColors.plum.withOpacity(.07), blurRadius: 30, offset: const Offset(0, 16)),
        BoxShadow(color: AppColors.lavender.withOpacity(.08), blurRadius: 6, offset: const Offset(0, 2)),
      ]),
      child: body,
    );
  }
}

/// Subtle 3D tilt + lift on hover (desktop/web); a press-scale on touch.
class Tilt3D extends StatefulWidget {
  final Widget child;
  const Tilt3D({super.key, required this.child});
  @override
  State<Tilt3D> createState() => _Tilt3DState();
}

class _Tilt3DState extends State<Tilt3D> {
  Offset _tilt = Offset.zero;
  bool _hover = false;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      return MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() {
          _hover = false;
          _tilt = Offset.zero;
        }),
        onHover: (e) {
          if (c.maxWidth <= 0) return;
          final h = c.maxHeight.isFinite && c.maxHeight > 0 ? c.maxHeight : 140.0;
          setState(() => _tilt = Offset(e.localPosition.dx / c.maxWidth - .5, e.localPosition.dy / h - .5));
        },
        child: Listener(
          onPointerDown: (_) => setState(() => _down = true),
          onPointerUp: (_) => setState(() => _down = false),
          onPointerCancel: (_) => setState(() => _down = false),
          child: TweenAnimationBuilder<Offset>(
            tween: Tween(begin: Offset.zero, end: _tilt),
            duration: const Duration(milliseconds: 180),
            builder: (context, t, child) {
              final m = Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateX(-t.dy * 0.12)
                ..rotateY(t.dx * 0.12);
              return AnimatedScale(
                scale: _down ? .98 : (_hover ? 1.015 : 1),
                duration: const Duration(milliseconds: 160),
                child: Transform(alignment: Alignment.center, transform: m, child: child),
              );
            },
            child: widget.child,
          ),
        ),
      );
    });
  }
}

/// Animated 3D statistic card.
class StatCard3D extends StatelessWidget {
  final String label;
  final num value;
  final String prefix;
  final String suffix;
  final IconData icon;
  final Color color;
  final String? caption;
  final VoidCallback? onTap;
  final bool rupee;
  const StatCard3D({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.prefix = '',
    this.suffix = '',
    this.caption,
    this.onTap,
    this.rupee = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tilt3D(
      child: GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              gradient: LinearGradient(colors: [color, Color.lerp(color, Colors.white, .35)!],
                  begin: Alignment.topLeft, end: Alignment.bottomRight),
              boxShadow: [BoxShadow(color: color.withOpacity(.45), blurRadius: 14, offset: const Offset(0, 7))],
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12.5, fontWeight: FontWeight.w500)),
              const SizedBox(height: 4),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: value.toDouble()),
                duration: const Duration(milliseconds: 1100),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    rupee ? _inrShort(v) : '$prefix${v.round()}$suffix',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink),
                  ),
                ),
              ),
              if (caption != null)
                Text(caption!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: color.withOpacity(.9), fontWeight: FontWeight.w600)),
            ]),
          ),
        ]),
      ),
    );
  }

  static String _inrShort(double v) {
    final n = v.round();
    final s = n.toString();
    if (s.length <= 3) return '₹$s';
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '₹${parts.join(',')},$last3';
  }
}

class StatusChip extends StatelessWidget {
  final String? text;
  final bool dense;
  const StatusChip(this.text, {super.key, this.dense = false});
  @override
  Widget build(BuildContext context) {
    final c = AppColors.status(text);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: dense ? 3 : 5),
      decoration: BoxDecoration(
        color: c.withOpacity(.12),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: c.withOpacity(.35)),
      ),
      child: Text(text == null || text!.isEmpty ? '—' : text!,
          style: TextStyle(color: Color.lerp(c, Colors.black, .25), fontSize: dense ? 11 : 12, fontWeight: FontWeight.w700)),
    );
  }
}

class DemoBadge extends StatelessWidget {
  final String text;
  const DemoBadge({super.key, this.text = 'DEMO DATA'});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppColors.gold, Color(0xFFE8D29E)]),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.plum, letterSpacing: .8)),
      );
}

class InfoBanner extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;
  const InfoBanner(this.text, {super.key, this.icon = Icons.info_outline, this.color = AppColors.lavender});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(.3)),
        ),
        child: Row(children: [
          Icon(icon, size: 18, color: Color.lerp(color, Colors.black, .3)),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12.5, color: AppColors.ink))),
        ]),
      );
}

class PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final List<Widget> actions;
  const PageHeader({super.key, required this.title, this.subtitle, required this.icon, this.actions = const []});
  @override
  Widget build(BuildContext context) {
    final titleRow = Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          gradient: AppColors.heroGradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: AppColors.plum.withOpacity(.3), blurRadius: 12, offset: const Offset(0, 6))],
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
      const SizedBox(width: 12),
      Flexible(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(
                child: Text(title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ink))),
            const SizedBox(width: 8),
            const DemoBadge(),
          ]),
          if (subtitle != null)
            Text(subtitle!, style: const TextStyle(color: AppColors.muted, fontSize: 12.5), maxLines: 2),
        ]),
      ),
    ]);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 10,
        spacing: 10,
        children: [titleRow, Wrap(spacing: 8, runSpacing: 8, children: actions)],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Container(width: 4, height: 18, decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: AppColors.ink)),
          ),
          if (trailing != null)
            Flexible(flex: 2, child: Align(alignment: Alignment.centerRight, child: trailing!)),
        ]),
      );
}

class EmptyState extends StatelessWidget {
  final String text;
  const EmptyState(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.inbox_outlined, size: 42, color: AppColors.muted.withOpacity(.6)),
          const SizedBox(height: 8),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
        ]),
      );
}

/// Staggered fade/slide entrance.
class Entrance extends StatelessWidget {
  final Widget child;
  final int index;
  const Entrance({super.key, required this.child, this.index = 0});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 380 + (index.clamp(0, 10)) * 60),
        curve: Curves.easeOutCubic,
        builder: (context, t, c) => Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, (1 - t) * 18), child: c),
        ),
        child: child,
      );
}

void showMessage(BuildContext context, String text, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: error ? AppColors.danger : AppColors.plum,
      content: Text(text),
    ));
}

Future<bool> confirm(BuildContext context, String title, String body, {String ok = 'Confirm', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        ElevatedButton(
          style: danger ? ElevatedButton.styleFrom(backgroundColor: AppColors.danger) : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(ok),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Fade + slide route used across the app.
Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, a, __, child) {
        final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: c,
          child: SlideTransition(position: Tween(begin: const Offset(0, .04), end: Offset.zero).animate(c), child: child),
        );
      },
    );

/// Responsive grid of fixed-ish height tiles.
class ResponsiveGrid extends StatelessWidget {
  final List<Widget> children;
  final double minTileWidth;
  final double spacing;
  const ResponsiveGrid({super.key, required this.children, this.minTileWidth = 230, this.spacing = 14});
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final cols = (c.maxWidth / minTileWidth).floor().clamp(1, 6);
      final w = (c.maxWidth - spacing * (cols - 1)) / cols;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [for (final ch in children) SizedBox(width: w, child: ch)],
      );
    });
  }
}
