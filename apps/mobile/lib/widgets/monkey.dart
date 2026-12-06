import 'dart:math';

import 'package:flutter/material.dart';

import '../core/brand.dart';

/// ลอว์ลิง the monkey, drawn in code so every outfit lines up on the same body.
/// Outfits: none, student, lanna, lanna_purple, suit, robe (see game/outfits.dart).
class LawlingMonkey extends StatelessWidget {
  final String outfit;
  final double size;
  const LawlingMonkey({super.key, this.outfit = 'none', this.size = 96});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(size: Size.square(size), painter: _MonkeyPainter(outfit)),
      );
}

class _MonkeyPainter extends CustomPainter {
  final String outfit;
  const _MonkeyPainter(this.outfit);

  static const fur = Color(0xFF7A4A25);
  static const furDark = Color(0xFF5E3519);
  static const skin = Color(0xFFF2CFA0);
  static const ear = Color(0xFFE9B68A);
  static const eye = Color(0xFF2A1A10);
  static const red = Color(0xFFC0392B);
  static const cream = Color(0xFFF2E6E1);

  @override
  void paint(Canvas c, Size sz) {
    final s = sz.width;
    Offset o(double x, double y) => Offset(x * s, y * s);
    Paint fill(Color col) => Paint()..color = col;
    void circle(double x, double y, double r, Color col) => c.drawCircle(o(x, y), r * s, fill(col));
    void oval(double x, double y, double rx, double ry, Color col, [double rot = 0]) {
      c.save();
      c.translate(x * s, y * s);
      c.rotate(rot);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: rx * 2 * s, height: ry * 2 * s), fill(col));
      c.restore();
    }

    void rrect(double x0, double y0, double x1, double y1, double r, Color col) =>
        c.drawRRect(RRect.fromLTRBR(x0 * s, y0 * s, x1 * s, y1 * s, Radius.circular(r * s)), fill(col));
    void poly(List<(double, double)> pts, Color col) {
      final p = Path()..moveTo(pts.first.$1 * s, pts.first.$2 * s);
      for (final (x, y) in pts.skip(1)) {
        p.lineTo(x * s, y * s);
      }
      c.drawPath(p..close(), fill(col));
    }

    // Tail, behind everything.
    c.drawPath(
      Path()
        ..moveTo(.68 * s, .86 * s)
        ..cubicTo(.90 * s, .90 * s, .95 * s, .62 * s, .82 * s, .60 * s),
      Paint()
        ..color = fur
        ..style = PaintingStyle.stroke
        ..strokeWidth = .035 * s
        ..strokeCap = StrokeCap.round,
    );

    // Body and sleeves in the outfit's colour.
    final cloth = switch (outfit) {
      'student' => const Color(0xFFF4F2EC),
      'suit' => const Color(0xFF2B2F3A),
      'lanna' => const Color(0xFF2C3E73),
      'lanna_purple' => const Color(0xFF4B2A6B),
      'robe' => const Color(0xFF15171C),
      _ => fur,
    };
    rrect(.30, .52, .70, .93, .15, cloth);
    final arm = outfit == 'robe' ? .075 : .055;
    oval(.275, .70, arm, .12, cloth, .25);
    oval(.725, .70, arm, .12, cloth, -.25);

    switch (outfit) {
      case 'none':
        oval(.5, .75, .12, .13, skin);
      case 'student':
        poly([(.42, .53), (.50, .58), (.47, .62)], Colors.white);
        poly([(.58, .53), (.50, .58), (.53, .62)], Colors.white);
        poly([(.485, .575), (.515, .575), (.51, .60), (.49, .60)], const Color(0xFF1E2A55));
        poly([(.49, .60), (.51, .60), (.525, .76), (.50, .80), (.475, .76)], const Color(0xFF1E2A55));
        circle(.405, .63, .012, Brand.brass);
      case 'suit':
        poly([(.42, .53), (.58, .53), (.50, .72)], Colors.white);
        poly([(.49, .56), (.51, .56), (.52, .69), (.50, .72), (.48, .69)], Brand.danger);
        poly([(.42, .53), (.50, .72), (.44, .70), (.38, .58)], const Color(0xFF3A3F4C));
        poly([(.58, .53), (.50, .72), (.56, .70), (.62, .58)], const Color(0xFF3A3F4C));
        circle(.5, .79, .011, const Color(0xFF0E1015));
        circle(.5, .85, .011, const Color(0xFF0E1015));
      case 'lanna' || 'lanna_purple':
        c.drawLine(o(.5, .56), o(.5, .78), Paint()
          ..color = const Color(0xFFE9E4D6)
          ..strokeWidth = .006 * s);
        for (final y in [.60, .66, .72]) {
          circle(.5, y, .011, const Color(0xFFE9E4D6));
        }
        _check(c, Rect.fromLTRB(.30 * s, .79 * s, .70 * s, .85 * s), s, _band); // ผ้าขาวม้า at the waist
      case 'robe':
        poly([(.40, .53), (.60, .53), (.50, .60)], Colors.white);
        rrect(.445, .56, .465, .93, 0, Brand.brass);
        rrect(.535, .56, .555, .93, 0, Brand.brass);
    }

    // Hands, ears, head, face.
    circle(.255, .81, .038, skin);
    circle(.745, .81, .038, skin);
    circle(.28, .33, .075, fur);
    circle(.72, .33, .075, fur);
    circle(.28, .33, .045, ear);
    circle(.72, .33, .045, ear);
    circle(.5, .34, .2, fur);
    circle(.435, .32, .08, skin);
    circle(.565, .32, .08, skin);
    oval(.5, .425, .13, .085, skin);
    oval(.44, .325, .022, .03, eye);
    oval(.56, .325, .022, .03, eye);
    circle(.447, .315, .008, Colors.white);
    circle(.567, .315, .008, Colors.white);
    oval(.487, .405, .008, .006, furDark);
    oval(.513, .405, .008, .006, furDark);
    c.drawPath(
      Path()
        ..moveTo(.455 * s, .445 * s)
        ..quadraticBezierTo(.5 * s, .485 * s, .545 * s, .445 * s),
      Paint()
        ..color = const Color(0xFF5A3418)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .012 * s
        ..strokeCap = StrokeCap.round,
    );
    circle(.39, .42, .022, const Color(0x59E9967A));
    circle(.61, .42, .022, const Color(0x59E9967A));

    if (outfit == 'lanna' || outfit == 'lanna_purple') {
      // ผ้าโพกหัว: a checked band across the forehead, clipped to the head, knot on the side.
      c.save();
      c.clipPath(Path()..addOval(Rect.fromCircle(center: o(.5, .34), radius: .2 * s)));
      _check(c, Rect.fromLTRB(.28 * s, .17 * s, .72 * s, .225 * s), s, _band);
      c.restore();
      poly([(.68, .19), (.78, .13), (.76, .22)], _band);
      poly([(.68, .21), (.79, .25), (.73, .28)], _band);
    }
    if (outfit == 'robe') circle(.5, .585, .014, Brand.brass);
  }

  /// The ผ้าขาวม้า colour: classic red, or purple for the purple Lanna outfit.
  Color get _band => outfit == 'lanna_purple' ? const Color(0xFF8E5BB5) : red;

  /// Checks in [band] and cream, like a ผ้าขาวม้า.
  void _check(Canvas c, Rect r, double s, Color band) {
    c.drawRect(r, Paint()..color = band);
    final cell = .02 * s;
    final light = Paint()..color = cream;
    for (var y = r.top, row = 0; y < r.bottom - .5; y += cell, row++) {
      for (var x = r.left + (row.isOdd ? cell : 0); x < r.right - .5; x += cell * 2) {
        c.drawRect(Rect.fromLTWH(x, y, min(cell, r.right - x), min(cell, r.bottom - y)), light);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MonkeyPainter old) => old.outfit != outfit;
}
