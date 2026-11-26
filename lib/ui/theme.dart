import 'package:flutter/material.dart';

/// IVF CARE premium palette.
class AppColors {
  static const pearl = Color(0xFFFAFAFC);
  static const lavender = Color(0xFFA78BFA);
  static const rose = Color(0xFFE9A5BC);
  static const gold = Color(0xFFD6B875);
  static const plum = Color(0xFF49324F);
  static const beige = Color(0xFFF5EFEA);
  static const teal = Color(0xFF36B6A5);
  static const ink = Color(0xFF2B1F30);
  static const muted = Color(0xFF8A7F90);
  static const danger = Color(0xFFD9546E);
  static const warn = Color(0xFFE3A23B);

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF5B3D63), plum, Color(0xFF2F2035)],
  );
  static const pageGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF7F3FF), pearl, Color(0xFFFBF1F4), beige],
    stops: [0, .35, .7, 1],
  );

  static const accentCycle = [lavender, rose, teal, gold, Color(0xFF7C6CF2), Color(0xFFEF8A7A)];

  static Color status(String? s) {
    final v = (s ?? '').toLowerCase();
    if (v.isEmpty) return muted;
    const good = ['signed', 'paid', 'completed', 'positive', 'fertilized', 'stored', 'active', 'reviewed',
      'reported', 'vitrified', 'handed to lab', 'clinical pregnancy', 'converted', 'valid', 'present', 'seen',
      'transferred', 'prepared', 'used', 'checked in', 'pregnant', 'cryopreserved', 'performed'];
    const bad = ['cancelled', 'negative', 'expired', 'discarded', 'arrested', 'not fertilized', 'abnormal',
      'dropped', 'no show', 'absent', 'inactive', 'discontinued', 'no fertilization', 'embryo development arrest'];
    const warnS = ['pending', 'partially paid', 'awaiting', 'follow-up', 'renewal due', 'on hold', 'scheduled',
      'in culture', 'processing', 'in lab', 'rescheduled', 'on leave', 'registered', 'new'];
    if (good.any((g) => v == g || v.startsWith(g))) return teal;
    if (bad.any((g) => v == g || v.startsWith(g))) return danger;
    if (warnS.any((g) => v == g || v.startsWith(g))) return warn;
    return lavender;
  }
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.lavender,
    primary: AppColors.plum,
    secondary: AppColors.lavender,
    tertiary: AppColors.teal,
    surface: Colors.white,
    brightness: Brightness.light,
  );
  OutlineInputBorder border(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: w));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.pearl,
    visualDensity: VisualDensity.standard,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
    }),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withOpacity(.85),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border(const Color(0xFFE4DDEA)),
      enabledBorder: border(const Color(0xFFE4DDEA)),
      focusedBorder: border(AppColors.lavender, 1.6),
      errorBorder: border(AppColors.danger),
      labelStyle: const TextStyle(color: AppColors.muted),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.plum,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.plum,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        side: const BorderSide(color: Color(0xFFD9CFE3)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textTheme: const TextTheme(
      headlineMedium: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink, letterSpacing: -.5),
      titleLarge: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
      titleMedium: TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink),
      bodyMedium: TextStyle(color: AppColors.ink),
    ),
  );
}

IconData iconFor(String name) {
  const m = <String, IconData>{
    'contact_phone': Icons.contact_phone_outlined,
    'people': Icons.people_alt_outlined,
    'person': Icons.person_outline,
    'event': Icons.event_note_outlined,
    'female': Icons.female,
    'male': Icons.male,
    'medical': Icons.medical_information_outlined,
    'cycle': Icons.autorenew_rounded,
    'monitor': Icons.monitor_heart_outlined,
    'opu': Icons.vaccines_outlined,
    'transfer': Icons.move_down_rounded,
    'pregnancy': Icons.pregnant_woman,
    'outcome': Icons.fact_check_outlined,
    'andrology': Icons.water_drop_outlined,
    'oocyte': Icons.circle_outlined,
    'fertilization': Icons.join_inner_rounded,
    'icsi': Icons.colorize_outlined,
    'embryo': Icons.bubble_chart_outlined,
    'cryo': Icons.ac_unit_rounded,
    'consent': Icons.assignment_turned_in_outlined,
    'billing': Icons.receipt_long_outlined,
    'package': Icons.inventory_2_outlined,
    'staff': Icons.badge_outlined,
    'dashboard': Icons.space_dashboard_outlined,
    'lab': Icons.biotech_outlined,
    'calendar': Icons.calendar_month_outlined,
    'chart': Icons.show_chart_rounded,
  };
  return m[name] ?? Icons.folder_outlined;
}
