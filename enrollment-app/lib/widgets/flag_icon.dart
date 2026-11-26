import 'package:flutter/material.dart';

/// Small drawn flags for the language switch. Painted rather than emoji so
/// they look the same on web, Android, iOS, and Windows (which has no flag
/// emoji glyphs).
class FlagIcon extends StatelessWidget {
  /// Language code: 'km' draws Cambodia, anything else the United Kingdom.
  final String language;
  final double width;

  const FlagIcon({super.key, required this.language, this.width = 24});

  @override
  Widget build(BuildContext context) {
    final height = width * 2 / 3;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(width * 0.14),
        border: Border.all(color: const Color(0x22000000), width: 0.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(width * 0.14),
        child: CustomPaint(
          size: Size(width, height),
          painter: language == 'km'
              ? const _CambodiaPainter()
              : const _UnitedKingdomPainter(),
        ),
      ),
    );
  }
}

class _CambodiaPainter extends CustomPainter {
  const _CambodiaPainter();

  static const _blue = Color(0xFF032EA1);
  static const _red = Color(0xFFE00025);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = _blue);
    canvas.drawRect(Rect.fromLTWH(0, h / 4, w, h / 2), Paint()..color = _red);

    // Simplified Angkor Wat: terrace, gallery, and five towers.
    final white = Paint()..color = Colors.white;
    canvas.drawRect(Rect.fromLTRB(w * .27, h * .62, w * .73, h * .67), white);
    canvas.drawRect(Rect.fromLTRB(w * .31, h * .55, w * .69, h * .62), white);
    void tower(double cx, double halfWidth, double top) {
      final base = h * .56;
      final shoulder = base - (base - top) * .4;
      canvas.drawPath(
        Path()
          ..moveTo(w * (cx - halfWidth), base)
          ..lineTo(w * (cx - halfWidth), shoulder)
          ..quadraticBezierTo(w * (cx - halfWidth * .6), top, w * cx, top)
          ..quadraticBezierTo(
            w * (cx + halfWidth * .6),
            top,
            w * (cx + halfWidth),
            shoulder,
          )
          ..lineTo(w * (cx + halfWidth), base)
          ..close(),
        white,
      );
    }

    tower(.35, .035, h * .42);
    tower(.65, .035, h * .42);
    tower(.42, .04, h * .37);
    tower(.58, .04, h * .37);
    tower(.5, .05, h * .30);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _UnitedKingdomPainter extends CustomPainter {
  const _UnitedKingdomPainter();

  static const _blue = Color(0xFF012169);
  static const _red = Color(0xFFC8102E);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = _blue);

    void diagonals(Color color, double stroke) {
      final paint = Paint()
        ..color = color
        ..strokeWidth = stroke;
      canvas.drawLine(Offset.zero, Offset(w, h), paint);
      canvas.drawLine(Offset(0, h), Offset(w, 0), paint);
    }

    diagonals(Colors.white, h * .2);
    diagonals(_red, h * .07);

    final white = Paint()..color = Colors.white;
    final red = Paint()..color = _red;
    canvas.drawRect(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: w,
        height: h * .33,
      ),
      white,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: h * .33,
        height: h,
      ),
      white,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: w,
        height: h * .2,
      ),
      red,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: h * .2,
        height: h,
      ),
      red,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
