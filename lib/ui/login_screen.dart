import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../auth/auth_service.dart';
import '../auth/roles.dart';
import 'theme.dart';
import 'widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  final _form = GlobalKey<FormState>();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _obscure = true;
  bool _remember = true;
  bool _busy = false;
  String? _error;
  late final AnimationController _spin =
      AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final last = AppScope.read(context).auth.rememberedUsername;
      if (last != null && _user.text.isEmpty) _user.text = last;
    });
  }

  @override
  void dispose() {
    _spin.dispose();
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 450)); // premium feel
    if (!mounted) return;
    final err = await AppScope.read(context).auth.login(_user.text, _pass.text, remember: _remember);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  void _fill(DemoAccount a) {
    setState(() {
      _user.text = a.username;
      _pass.text = a.password;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 980;
    final hero = _HeroPanel(spin: _spin, compact: !wide);
    final card = _loginCard(context);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        child: Stack(children: [
          Positioned.fill(child: AnimatedBuilder(animation: _spin, builder: (_, __) => CustomPaint(painter: _ParticlePainter(_spin.value)))),
          SafeArea(
            child: wide
                ? Row(children: [
                    Expanded(flex: 11, child: hero),
                    Expanded(
                      flex: 9,
                      child: Center(
                        child: SingleChildScrollView(padding: const EdgeInsets.all(32), child: card),
                      ),
                    ),
                  ])
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    child: Column(children: [hero, const SizedBox(height: 8), card]),
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _loginCard(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Entrance(
        child: GlassCard(
          blur: true,
          padding: const EdgeInsets.fromLTRB(26, 28, 26, 22),
          gradient: LinearGradient(colors: [Colors.white.withOpacity(.94), Colors.white.withOpacity(.82)]),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const Expanded(
                  child: Text('Welcome back',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink)),
                ),
                const DemoBadge(text: 'DEMO'),
              ]),
              const SizedBox(height: 4),
              const Text('Sign in with your username and password',
                  style: TextStyle(color: AppColors.muted, fontSize: 13)),
              const SizedBox(height: 22),
              TextFormField(
                controller: _user,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.username],
                decoration: const InputDecoration(labelText: 'Username', prefixIcon: Icon(Icons.person_outline)),
                validator: AuthService.validateUsername,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _pass,
                obscureText: _obscure,
                onFieldSubmitted: (_) => _submit(),
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: _obscure ? 'Show password' : 'Hide password',
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: AuthService.validatePassword,
              ),
              const SizedBox(height: 8),
              Row(children: [
                Checkbox(
                  value: _remember,
                  activeColor: AppColors.plum,
                  onChanged: (v) => setState(() => _remember = v ?? false),
                ),
                const Text('Remember me', style: TextStyle(fontSize: 13)),
                const Spacer(),
                TextButton(
                  onPressed: () => showMessage(context,
                      'Demo app: passwords are fixed. See the demonstration credentials below.'),
                  child: const Text('Forgot password?', style: TextStyle(fontSize: 12.5)),
                ),
              ]),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _error == null
                    ? const SizedBox.shrink()
                    : Padding(
                        key: ValueKey(_error),
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InfoBanner(_error!, icon: Icons.error_outline, color: AppColors.danger),
                      ),
              ),
              const SizedBox(height: 4),
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(colors: [AppColors.plum, Color(0xFF7A5585)]),
                  boxShadow: [BoxShadow(color: AppColors.plum.withOpacity(.4), blurRadius: 18, offset: const Offset(0, 8))],
                ),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent),
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                      : const Text('Sign In', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                ),
              ),
              const SizedBox(height: 22),
              _credentials(),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _credentials() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.beige.withOpacity(.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold.withOpacity(.5)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.key_outlined, size: 16, color: AppColors.plum),
          SizedBox(width: 6),
          Expanded(
            child: Text('DEMONSTRATION-ONLY CREDENTIALS',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.plum, letterSpacing: .6)),
          ),
        ]),
        const SizedBox(height: 4),
        const Text('Tap a role to fill the form. Fictional accounts – not for any real system.',
            style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final a in demoAccounts)
            Tooltip(
              message: '${a.username} / ${a.password}',
              child: ActionChip(
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFE6DCEB)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                label: Text.rich(TextSpan(children: [
                  TextSpan(text: '${a.role.label}\n', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5)),
                  TextSpan(text: '${a.username} · ${a.password}', style: const TextStyle(fontSize: 10.5, color: AppColors.muted)),
                ])),
                onPressed: () => _fill(a),
              ),
            ),
        ]),
      ]),
    );
  }
}

class _HeroPanel extends StatelessWidget {
  final Animation<double> spin;
  final bool compact;
  const _HeroPanel({required this.spin, required this.compact});
  @override
  Widget build(BuildContext context) {
    final emblem = SizedBox(
      width: compact ? 130 : 280,
      height: compact ? 130 : 280,
      child: AnimatedBuilder(animation: spin, builder: (_, __) => CustomPaint(painter: EmbryoEmblemPainter(spin.value))),
    );
    final text = Column(
      crossAxisAlignment: compact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('IVF CARE',
            style: TextStyle(
                color: Colors.white, fontSize: compact ? 30 : 46, fontWeight: FontWeight.w900, letterSpacing: 4)),
        Text('Fertility & Embryology Management ERP',
            textAlign: compact ? TextAlign.center : TextAlign.start,
            style: TextStyle(color: AppColors.gold, fontSize: compact ? 13.5 : 17, fontWeight: FontWeight.w600)),
        if (!compact) ...[
          const SizedBox(height: 22),
          for (final f in const [
            (Icons.people_alt_outlined, 'Couple files, consultations & investigations'),
            (Icons.biotech_outlined, 'Embryology lab: oocytes → fertilization → blastocyst'),
            (Icons.ac_unit_rounded, 'Cryobank with tank → canister → goblet → cane → straw'),
            (Icons.insights_outlined, 'Role-based dashboards for 9 clinic roles'),
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                      color: Colors.white.withOpacity(.10),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white.withOpacity(.15))),
                  child: Icon(f.$1, color: AppColors.rose, size: 18),
                ),
                const SizedBox(width: 12),
                Flexible(child: Text(f.$2, style: TextStyle(color: Colors.white.withOpacity(.88), fontSize: 14))),
              ]),
            ),
          const SizedBox(height: 26),
        ],
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            color: Colors.white.withOpacity(.08),
            border: Border.all(color: AppColors.gold.withOpacity(.5)),
          ),
          child: const Text('Demonstration application · fictional data only · not for clinical use',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 11.5)),
        ),
      ],
    );
    if (compact) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(children: [emblem, const SizedBox(height: 6), text]),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(56, 32, 24, 32),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
        emblem,
        const SizedBox(height: 28),
        text,
      ]),
    );
  }
}

/// Abstract, non-clinical 3D-style emblem: a translucent zona with softly
/// shaded blastomere spheres orbiting inside. Illustrative branding only.
class EmbryoEmblemPainter extends CustomPainter {
  final double t;
  EmbryoEmblemPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    // glow
    canvas.drawCircle(c, r, Paint()..shader = RadialGradient(colors: [AppColors.lavender.withOpacity(.35), Colors.transparent])
        .createShader(Rect.fromCircle(center: c, radius: r)));
    // orbit rings (3D ellipse illusion)
    for (var k = 0; k < 3; k++) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(t * math.pi * 2 * (k.isEven ? 1 : -1) * .5 + k * 1.05);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: r * 1.85, height: r * .62),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = [AppColors.gold, AppColors.rose, AppColors.teal][k].withOpacity(.45),
      );
      final a = t * math.pi * 4 + k * 2;
      canvas.drawCircle(Offset(math.cos(a) * r * .925, math.sin(a) * r * .31), r * .035,
          Paint()..color = [AppColors.gold, AppColors.rose, AppColors.teal][k]);
      canvas.restore();
    }
    // zona pellucida
    final zr = r * .58;
    canvas.drawCircle(c, zr, Paint()..shader = RadialGradient(
      center: const Alignment(-.35, -.4),
      colors: [Colors.white.withOpacity(.55), AppColors.lavender.withOpacity(.25), AppColors.plum.withOpacity(.25)],
      stops: const [0, .6, 1],
    ).createShader(Rect.fromCircle(center: c, radius: zr)));
    canvas.drawCircle(c, zr, Paint()..style = PaintingStyle.stroke..strokeWidth = r * .035..color = Colors.white.withOpacity(.55));
    // blastomeres – sorted by depth for a 3D look
    final cells = <(Offset, double, double)>[];
    for (var i = 0; i < 8; i++) {
      final a = i / 8 * math.pi * 2 + t * math.pi * 2;
      final depth = math.sin(a + i);
      final pos = c + Offset(math.cos(a) * zr * .45, math.sin(a * 1.0) * zr * .30 + math.cos(i * 1.7) * zr * .12);
      cells.add((pos, depth, zr * (.26 + depth * .04)));
    }
    cells.sort((a, b) => a.$2.compareTo(b.$2));
    for (final cell in cells) {
      final rect = Rect.fromCircle(center: cell.$1, radius: cell.$3);
      canvas.drawCircle(cell.$1 + Offset(0, cell.$3 * .15), cell.$3, Paint()..color = AppColors.plum.withOpacity(.18));
      canvas.drawCircle(cell.$1, cell.$3, Paint()..shader = RadialGradient(
        center: const Alignment(-.4, -.45),
        colors: [Colors.white, Color.lerp(AppColors.rose, AppColors.lavender, (cell.$2 + 1) / 2)!, AppColors.plum.withOpacity(.85)],
        stops: const [0, .55, 1],
      ).createShader(rect));
    }
  }

  @override
  bool shouldRepaint(covariant EmbryoEmblemPainter old) => old.t != t;
}

class _ParticlePainter extends CustomPainter {
  final double t;
  _ParticlePainter(this.t);
  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7);
    for (var i = 0; i < 26; i++) {
      final x = rnd.nextDouble() * size.width;
      final baseY = rnd.nextDouble() * size.height;
      final speed = .3 + rnd.nextDouble();
      final y = (baseY - t * size.height * speed * .25) % size.height;
      final rad = 2 + rnd.nextDouble() * 6;
      final col = [AppColors.lavender, AppColors.rose, AppColors.gold][i % 3];
      canvas.drawCircle(Offset(x, y), rad, Paint()..color = col.withOpacity(.10 + rnd.nextDouble() * .15));
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter old) => old.t != t;
}
