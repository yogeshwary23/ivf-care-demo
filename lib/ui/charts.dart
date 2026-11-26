// Lightweight animated charts drawn with CustomPainter (no third-party chart
// dependency – keeps the Web/Android build simple and fast on low-end devices).
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

class ChartSeries {
  final String name;
  final Color color;
  final List<double?> values;
  const ChartSeries(this.name, this.color, this.values);
}

class _Anim extends StatelessWidget {
  final Widget Function(double t) builder;
  const _Anim(this.builder);
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1000),
        curve: Curves.easeOutCubic,
        builder: (_, t, __) => builder(t),
      );
}

void _text(Canvas c, String s, Offset o, {double size = 10, Color color = AppColors.muted, bool center = false,
    bool right = false, FontWeight w = FontWeight.w500}) {
  final tp = TextPainter(
    text: TextSpan(text: s, style: TextStyle(fontSize: size, color: color, fontWeight: w)),
    textDirection: TextDirection.ltr,
  )..layout();
  var dx = o.dx;
  if (center) dx -= tp.width / 2;
  if (right) dx -= tp.width;
  tp.paint(c, Offset(dx, o.dy - tp.height / 2));
}

double _niceMax(double v) {
  if (v <= 0) return 1;
  final mag = math.pow(10, (math.log(v) / math.ln10).floor()).toDouble();
  for (final m in [1.0, 2.0, 2.5, 5.0, 10.0]) {
    if (m * mag >= v) return m * mag;
  }
  return 10 * mag;
}

String _short(double v) {
  if (v >= 10000000) return '${(v / 10000000).toStringAsFixed(1)}Cr';
  if (v >= 100000) return '${(v / 100000).toStringAsFixed(1)}L';
  if (v >= 1000) return '${(v / 1000).toStringAsFixed(v >= 10000 ? 0 : 1)}k';
  return v % 1 == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
}

// ───────────────────────── Bar chart ─────────────────────────
class BarChart extends StatelessWidget {
  final List<String> labels;
  final List<ChartSeries> series;
  final double height;
  const BarChart({super.key, required this.labels, required this.series, this.height = 220});
  @override
  Widget build(BuildContext context) => Column(children: [
        SizedBox(height: height, child: _Anim((t) => CustomPaint(size: Size.infinite, painter: _BarPainter(labels, series, t)))),
        if (series.length > 1) Legend(items: [for (final s in series) (s.name, s.color)]),
      ]);
}

class _BarPainter extends CustomPainter {
  final List<String> labels;
  final List<ChartSeries> series;
  final double t;
  _BarPainter(this.labels, this.series, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    const left = 34.0, bottom = 22.0, top = 14.0;
    final w = size.width - left, h = size.height - bottom - top;
    var maxV = 0.0;
    for (final s in series) {
      for (final v in s.values) {
        if (v != null && v > maxV) maxV = v;
      }
    }
    maxV = _niceMax(maxV);
    final grid = Paint()..color = const Color(0xFFEDE7F2)..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = top + h - h * i / 4;
      canvas.drawLine(Offset(left, y), Offset(size.width, y), grid);
      _text(canvas, _short(maxV * i / 4), Offset(left - 6, y), right: true);
    }
    if (labels.isEmpty) return;
    final groupW = w / labels.length;
    final barW = math.min(26.0, groupW * .7 / series.length);
    for (var i = 0; i < labels.length; i++) {
      final gx = left + groupW * i + (groupW - barW * series.length) / 2;
      for (var s = 0; s < series.length; s++) {
        final v = i < series[s].values.length ? (series[s].values[i] ?? 0) : 0.0;
        final bh = h * (v / maxV) * t;
        final rect = Rect.fromLTWH(gx + s * barW, top + h - bh, barW - 3, bh);
        final c = series[s].color;
        canvas.drawRRect(
          RRect.fromRectAndCorners(rect, topLeft: const Radius.circular(6), topRight: const Radius.circular(6)),
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [c, Color.lerp(c, Colors.white, .45)!],
            ).createShader(rect),
        );
        if (series.length == 1 && t > .95 && v > 0) {
          _text(canvas, _short(v), Offset(rect.center.dx, rect.top - 8), center: true, color: AppColors.ink,
              w: FontWeight.w700);
        }
      }
      _text(canvas, labels[i], Offset(left + groupW * i + groupW / 2, size.height - 9), center: true);
    }
  }

  @override
  bool shouldRepaint(covariant _BarPainter o) => o.t != t || o.series != series;
}

// ───────────────────────── Line chart ─────────────────────────
class LineChart extends StatelessWidget {
  final List<String> labels;
  final List<ChartSeries> series;
  final double height;
  final bool area;
  const LineChart({super.key, required this.labels, required this.series, this.height = 220, this.area = true});
  @override
  Widget build(BuildContext context) => Column(children: [
        SizedBox(
            height: height,
            child: _Anim((t) => CustomPaint(size: Size.infinite, painter: _LinePainter(labels, series, t, area)))),
        if (series.length > 1) Legend(items: [for (final s in series) (s.name, s.color)]),
      ]);
}

class _LinePainter extends CustomPainter {
  final List<String> labels;
  final List<ChartSeries> series;
  final double t;
  final bool area;
  _LinePainter(this.labels, this.series, this.t, this.area);

  @override
  void paint(Canvas canvas, Size size) {
    const left = 38.0, bottom = 22.0, top = 12.0, right = 10.0;
    final w = size.width - left - right, h = size.height - bottom - top;
    var maxV = 0.0;
    for (final s in series) {
      for (final v in s.values) {
        if (v != null && v > maxV) maxV = v;
      }
    }
    maxV = _niceMax(maxV);
    final grid = Paint()..color = const Color(0xFFEDE7F2)..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = top + h - h * i / 4;
      canvas.drawLine(Offset(left, y), Offset(size.width - right, y), grid);
      _text(canvas, _short(maxV * i / 4), Offset(left - 6, y), right: true);
    }
    final n = labels.length;
    if (n == 0) return;
    double xOf(int i) => left + (n == 1 ? w / 2 : w * i / (n - 1));
    final step = (n / 8).ceil();
    for (var i = 0; i < n; i += step) {
      _text(canvas, labels[i], Offset(xOf(i), size.height - 9), center: true);
    }
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, left + w * t + 4, size.height));
    for (final s in series) {
      final pts = <Offset>[];
      for (var i = 0; i < n && i < s.values.length; i++) {
        final v = s.values[i];
        if (v == null) continue;
        pts.add(Offset(xOf(i), top + h - h * (v / maxV)));
      }
      if (pts.isEmpty) continue;
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length; i++) {
        final p0 = pts[i - 1], p1 = pts[i];
        final mx = (p0.dx + p1.dx) / 2;
        path.cubicTo(mx, p0.dy, mx, p1.dy, p1.dx, p1.dy);
      }
      if (area && pts.length > 1) {
        final fill = Path.from(path)
          ..lineTo(pts.last.dx, top + h)
          ..lineTo(pts.first.dx, top + h)
          ..close();
        canvas.drawPath(
          fill,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [s.color.withOpacity(.28), s.color.withOpacity(0)],
            ).createShader(Rect.fromLTWH(0, top, size.width, h)),
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = s.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
      );
      for (final p in pts) {
        canvas.drawCircle(p, 4.2, Paint()..color = Colors.white);
        canvas.drawCircle(p, 3, Paint()..color = s.color);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LinePainter o) => o.t != t || o.series != series;
}

// ───────────────────────── Donut chart ─────────────────────────
class DonutChart extends StatelessWidget {
  final List<(String, double, Color)> segments;
  final String centerLabel;
  final double size;
  const DonutChart({super.key, required this.segments, this.centerLabel = '', this.size = 170});
  @override
  Widget build(BuildContext context) {
    final total = segments.fold<double>(0, (a, s) => a + s.$2);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 18,
      runSpacing: 12,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: _Anim((t) => CustomPaint(
                painter: _DonutPainter(segments, t),
                child: Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_short(total), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink)),
                    Text(centerLabel, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                  ]),
                ),
              )),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final s in segments)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 10, height: 10, decoration: BoxDecoration(color: s.$3, borderRadius: BorderRadius.circular(3))),
                  const SizedBox(width: 8),
                  Text('${s.$1}  ', style: const TextStyle(fontSize: 12.5)),
                  Text(_short(s.$2), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                ]),
              ),
          ],
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<(String, double, Color)> segs;
  final double t;
  _DonutPainter(this.segs, this.t);
  @override
  void paint(Canvas canvas, Size size) {
    final total = segs.fold<double>(0, (a, s) => a + s.$2);
    final rect = Offset.zero & size;
    final stroke = size.width * .16;
    final r = rect.deflate(stroke / 2 + 4);
    canvas.drawArc(r, 0, math.pi * 2, false,
        Paint()..style = PaintingStyle.stroke..strokeWidth = stroke..color = const Color(0xFFF1ECF5));
    if (total <= 0) return;
    var start = -math.pi / 2;
    for (final s in segs) {
      final sweep = math.pi * 2 * (s.$2 / total) * t;
      if (sweep > 0) {
        // soft 3D shadow ring
        canvas.drawArc(r.shift(const Offset(0, 3)), start, sweep, false,
            Paint()..style = PaintingStyle.stroke..strokeWidth = stroke..color = s.$3.withOpacity(.18));
        canvas.drawArc(r, start, math.max(0, sweep - .03), false,
            Paint()..style = PaintingStyle.stroke..strokeWidth = stroke..color = s.$3);
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter o) => o.t != t || o.segs != segs;
}

class Legend extends StatelessWidget {
  final List<(String, Color)> items;
  const Legend({super.key, required this.items});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Wrap(spacing: 14, runSpacing: 6, alignment: WrapAlignment.center, children: [
          for (final i in items)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: i.$2, borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: 6),
              Text(i.$1, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            ]),
        ]),
      );
}

/// Horizontal multi-step progress used for cycle / embryo timelines.
class StageStepper extends StatelessWidget {
  final List<String> stages;
  final int current; // index of current stage
  final bool cancelled;
  const StageStepper({super.key, required this.stages, required this.current, this.cancelled = false});
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (var i = 0; i < stages.length; i++) ...[
          _StepDot(label: stages[i], index: i, state: i < current ? 2 : (i == current ? 1 : 0), cancelled: cancelled),
          if (i < stages.length - 1)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: i < current ? 1 : 0),
              duration: Duration(milliseconds: 500 + i * 80),
              builder: (_, v, __) => Container(
                width: 46,
                height: 4,
                margin: const EdgeInsets.only(bottom: 30),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: LinearGradient(colors: [
                    Color.lerp(const Color(0xFFE9E2EF), AppColors.teal, v)!,
                    Color.lerp(const Color(0xFFE9E2EF), AppColors.lavender, v)!,
                  ]),
                ),
              ),
            ),
        ],
      ]),
    );
  }
}

class _StepDot extends StatelessWidget {
  final String label;
  final int index;
  final int state; // 0 todo, 1 current, 2 done
  final bool cancelled;
  const _StepDot({required this.label, required this.index, required this.state, required this.cancelled});
  @override
  Widget build(BuildContext context) {
    final color = cancelled && state == 1
        ? AppColors.danger
        : state == 2
            ? AppColors.teal
            : state == 1
                ? AppColors.lavender
                : const Color(0xFFD9D1E0);
    return SizedBox(
      width: 92,
      child: Column(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          width: state == 1 ? 40 : 32,
          height: state == 1 ? 40 : 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [Color.lerp(color, Colors.white, .45)!, color], center: const Alignment(-.3, -.4)),
            boxShadow: state > 0 ? [BoxShadow(color: color.withOpacity(.45), blurRadius: 12, offset: const Offset(0, 5))] : null,
          ),
          child: Center(
            child: state == 2
                ? const Icon(Icons.check, color: Colors.white, size: 17)
                : Text('${index + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 30,
          child: Text(label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: state == 1 ? FontWeight.w800 : FontWeight.w500,
                  color: state == 0 ? AppColors.muted : AppColors.ink)),
        ),
      ]),
    );
  }
}
