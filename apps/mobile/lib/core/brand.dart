import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Lawlingo brand tokens: the look of a Thai official legal document.
/// White paper, black ink, brass for emphasis, red only for stamps and
/// mistakes, thin rules instead of shadows, TH Sarabun-style type.
/// Old token names (blue, gold, sky...) are kept so every screen follows.
class Brand {
  Brand._();

  // Ink and brass
  static const Color ink = Color(0xFF1E2430); // headings, primary buttons
  static const Color blueDeep = ink; // primary actions
  static const Color brass = Color(0xFF8A6A2F); // labels, progress, highlights
  static const Color brassSoft = Color(0xFFF4EFE4);
  static const Color blue = brass; // old "tint" name
  static const Color gold = brass; // old XP/streak name
  static const Color pearl = Color(0xFFFAF8F4);

  // Paper and text
  static const Color sky = Colors.white; // page background
  static const Color skySoft = pearl;
  static const Color card = Colors.white;
  static const Color line = Color(0xFFD9D3C7); // hairlines
  static const Color text = Color(0xFF1F1F1F);
  static const Color muted = Color(0xFF5E5A52);
  static const Color disabled = Color(0xFFE9E5DC);
  static const Color disabledText = Color(0xFF9A958A);

  // Verdicts (stamps)
  static const Color green = Color(0xFF1F6B3A);
  static const Color greenDeep = Color(0xFF174F2B);
  static const Color greenSoft = Color(0xFFEDF4EF);
  static const Color danger = Color(0xFFB42318);
  static const Color dangerSoft = Color(0xFFFBEDEB);
  static const Color closeSoft = Color(0xFFF7F1E4);

  static const double radius = 8;
  static const double radiusSmall = 6;
  static const double gap = 16;

  /// One theme for the whole app: flat, ruled, no tinted Material surfaces.
  static ThemeData theme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: ink,
      primary: ink,
      onPrimary: Colors.white,
      secondary: brass,
      onSecondary: Colors.white,
      surface: Colors.white,
      surfaceTint: Colors.transparent,
      error: danger,
    );
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSmall));
    const label = TextStyle(fontFamily: 'Sarabun', fontSize: 19, fontWeight: FontWeight.w700);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Sarabun',
      scaffoldBackgroundColor: sky,
      dividerColor: line,
      cardTheme: CardThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius), side: const BorderSide(color: line)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ink,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 54),
          shape: shape,
          textStyle: label,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ink,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(64, 54),
          shape: shape,
          textStyle: label,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          minimumSize: const Size(64, 54),
          side: const BorderSide(color: ink, width: 1.2),
          shape: shape,
          textStyle: label,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: brass,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontFamily: 'Sarabun', fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? ink : null),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? ink : muted),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(radiusSmall), borderSide: const BorderSide(color: line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(radiusSmall), borderSide: const BorderSide(color: line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(radiusSmall), borderSide: const BorderSide(color: ink, width: 1.6)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: brassSoft,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSmall)),
        labelStyle: const TextStyle(fontFamily: 'Sarabun', color: ink),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: brass, linearTrackColor: line),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        foregroundColor: ink,
        elevation: 0,
        centerTitle: true,
        shape: Border(bottom: BorderSide(color: line)),
        titleTextStyle: TextStyle(fontFamily: 'Sarabun', fontSize: 21, fontWeight: FontWeight.w700, color: ink),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(radius))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
      snackBarTheme: const SnackBarThemeData(backgroundColor: ink, behavior: SnackBarBehavior.floating),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: brassSoft,
        elevation: 0,
        height: 64,
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? ink : muted)),
        labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
              fontFamily: 'Sarabun',
              fontSize: 13,
              fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
              color: s.contains(WidgetState.selected) ? ink : muted,
            )),
      ),
    );
  }
}

const _thaiDigits = '๐๑๒๓๔๕๖๗๘๙';

/// Show Thai digits (๐–๙) as Arabic digits (0–9). The app uses Arabic numerals
/// everywhere, including statute text and AI answers that arrive with Thai digits.
String arabic(String s) => s.replaceAllMapped(RegExp('[๐-๙]'), (m) => '${_thaiDigits.indexOf(m[0]!)}');

/// Small brass heading used like "เรื่อง" on an official letter.
class SectionLabel extends StatelessWidget {
  final String text;
  final Color color;
  const SectionLabel(this.text, {super.key, this.color = Brand.brass});

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color, letterSpacing: 0.4),
      );
}

/// A round seal: two brass rings and the scales of justice. A generic
/// symbol, not any court's emblem.
class Seal extends StatelessWidget {
  final double size;
  final Color color;
  final IconData icon;
  const Seal({super.key, this.size = 40, this.color = Brand.brass, this.icon = Icons.balance_rounded});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color, width: math.max(1.2, size / 28))),
        padding: EdgeInsets.all(size * 0.07),
        child: Container(
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color, width: math.max(0.8, size / 60))),
          alignment: Alignment.center,
          child: Icon(icon, size: size * 0.5, color: color),
        ),
      ),
    );
  }
}

/// A rubber stamp: bordered capitals, slightly turned, in the verdict colour.
class Stamp extends StatelessWidget {
  final String text;
  final Color color;
  final double fontSize;
  final double turn;
  const Stamp(this.text, {super.key, this.color = Brand.danger, this.fontSize = 20, this.turn = -0.05});

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: turn,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: fontSize * 0.6, vertical: fontSize * 0.12),
          decoration: BoxDecoration(
            border: Border.all(color: color, width: math.max(2, fontSize / 9)),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(text, style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700, color: color, height: 1.25)),
        ),
      );
}

/// A row like a form line: label on the left, value on the right, dotted rule between.
class LedgerRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  const LedgerRow(this.label, this.value, {super.key, this.valueColor = Brand.ink});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(label, style: const TextStyle(fontSize: 17, color: Brand.text)),
        const SizedBox(width: 8),
        const Expanded(child: _Dots()),
        const SizedBox(width: 8),
        Text(value,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: valueColor, fontFeatures: const [FontFeature.tabularFigures()])),
      ]),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: LayoutBuilder(
          builder: (_, c) => Text(
            '·' * math.max(0, (c.maxWidth / 5).floor()),
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: const TextStyle(fontSize: 12, color: Brand.line, height: 1, letterSpacing: 1),
          ),
        ),
      );
}

/// The colour at [v] (0–1) along a progress rule: brass when starting,
/// amber half way, green when nearly full (Ton, 29 Nov).
Color progressColor(double v) {
  const stops = [(0.0, Brand.brass), (0.5, Color(0xFFC9952B)), (0.85, Color(0xFF5E8A2E)), (1.0, Brand.green)];
  final t = v.clamp(0.0, 1.0);
  for (var i = 1; i < stops.length; i++) {
    final (x0, c0) = stops[i - 1];
    final (x1, c1) = stops[i];
    if (t <= x1) return Color.lerp(c0, c1, (t - x0) / (x1 - x0))!;
  }
  return Brand.green;
}

/// A thin progress rule. The filled part shades from brass to [progressColor]
/// of its own value, so a bar close to full ends in green. Pass [color] for one flat colour.
class RuleBar extends StatelessWidget {
  final double value;
  final Color? color;
  final double height;
  const RuleBar({super.key, required this.value, this.color, this.height = 6});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0, 1).toDouble()),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        builder: (_, v, _) => ClipRRect(
          borderRadius: BorderRadius.circular(height / 2),
          child: SizedBox(
            height: height,
            child: Stack(children: [
              const Positioned.fill(child: ColoredBox(color: Brand.line)),
              FractionallySizedBox(
                widthFactor: v,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    gradient: color != null ? null : LinearGradient(colors: [Brand.brass, progressColor(v)]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
}

/// In-game currency: bananas (เจ้าลอว์ is a monkey). A small drawn banana,
/// so it renders the same on every device without an emoji font.
class BananaIcon extends StatelessWidget {
  final double size;
  const BananaIcon({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: CustomPaint(size: Size.square(size), painter: const _BananaPainter()));
}

class _BananaPainter extends CustomPainter {
  const _BananaPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    const stem = Color(0xFF6B5124);
    final body = Path()
      ..moveTo(0.20 * w, 0.22 * h)
      ..cubicTo(0.02 * w, 0.70 * h, 0.46 * w, 1.02 * h, 0.94 * w, 0.58 * h)
      ..cubicTo(0.72 * w, 0.70 * h, 0.40 * w, 0.62 * h, 0.28 * w, 0.26 * h)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0xFFE8C140));
    if (w >= 24) {
      canvas.drawPath(
          Path()
            ..moveTo(0.30 * w, 0.44 * h)
            ..cubicTo(0.38 * w, 0.66 * h, 0.60 * w, 0.76 * h, 0.84 * w, 0.66 * h),
          Paint()
            ..color = const Color(0xFFC9A02F)
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.04
            ..strokeCap = StrokeCap.round);
    }
    canvas.drawPath(
        body,
        Paint()
          ..color = Brand.brass
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, w * 0.06)
          ..strokeJoin = StrokeJoin.round);
    canvas.drawLine(
        Offset(0.24 * w, 0.24 * h),
        Offset(0.21 * w, 0.09 * h),
        Paint()
          ..color = stem
          ..strokeWidth = math.max(1.6, w * 0.11)
          ..strokeCap = StrokeCap.round);
    canvas.drawCircle(Offset(0.93 * w, 0.58 * h), math.max(0.8, w * 0.045), Paint()..color = stem);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
