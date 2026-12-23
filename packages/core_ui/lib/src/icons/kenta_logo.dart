import 'package:flutter/widgets.dart';

/// Shape of the plum tile behind the "K".
enum KentaLogoTile {
  /// Rounded tile (the app's own logo and the classic Android icon).
  rounded,

  /// Full square with no rounded corners (iOS icon: the system rounds it).
  square,

  /// No tile: only the "K" (foreground layer of the Android adaptive icon).
  none,
}

/// The Kenta mark, drawn like the prototype's SVG (200 x 200 viewBox): a
/// rounded plum tile with a titanium "K" made of a stem, two branches and two
/// dots. Decorative unless [semanticLabel] is given.
class KentaLogo extends StatelessWidget {
  const KentaLogo({
    this.size = 112,
    this.semanticLabel,
    this.tile = KentaLogoTile.rounded,
    super.key,
  });

  final double size;
  final KentaLogoTile tile;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final painted = RepaintBoundary(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: KentaLogoPainter(tile)),
      ),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: painted);
    return Semantics(image: true, label: semanticLabel, child: painted);
  }
}

/// Paints the mark on a 200 x 200 viewBox scaled to the canvas. Public so the
/// launcher icons can be drawn from the same geometry (`tool/render_icons.dart`).
class KentaLogoPainter extends CustomPainter {
  const KentaLogoPainter([this.tile = KentaLogoTile.rounded]);

  final KentaLogoTile tile;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 200, size.height / 200);
    // Tile.
    if (tile != KentaLogoTile.none) {
      const bounds = Rect.fromLTWH(0, 0, 200, 200);
      final paint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3E2A4A), Color(0xFF2B1C33)],
        ).createShader(bounds);
      if (tile == KentaLogoTile.rounded) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(bounds, const Radius.circular(45)),
          paint,
        );
      } else {
        canvas.drawRect(bounds, paint);
      }
    }
    // Content group: translate(100 100) scale(.66) translate(-101 -100).
    canvas.translate(100, 100);
    canvas.scale(.66);
    canvas.translate(-101, -100);

    final strokeShader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFAF8F5), Color(0xFFD9D3CC), Color(0xFFA79FA8)],
      stops: [0, .45, 1],
    ).createShader(const Rect.fromLTRB(40, 20, 140, 180));

    final shadow = Paint()
      ..color = const Color(0x801E1830)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = strokeShader;
    final shadowStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = shadow.color
      ..maskFilter = shadow.maskFilter;

    final branches = Path()
      ..moveTo(110.6, 61.1)
      ..lineTo(66, 100)
      ..lineTo(110.6, 138.9);
    const stemTop = Offset(62, 38);
    const stemBottom = Offset(62, 162);

    // Everything casts one drop shadow (dy 7, sigma 6), like the SVG filter.
    for (final dot in [
      (const Offset(140, 36), const Color(0xFFD9D3CC)),
      (const Offset(140, 164), const Color(0xFFBDB4B0)),
    ]) {
      canvas.drawCircle(dot.$1.translate(0, 7), 16, shadow);
    }
    canvas
      ..drawLine(
        stemTop.translate(0, 7),
        stemBottom.translate(0, 7),
        shadowStroke,
      )
      ..drawPath(branches.shift(const Offset(0, 7)), shadowStroke)
      ..drawLine(stemTop, stemBottom, stroke)
      ..drawPath(branches, stroke)
      ..drawCircle(
        const Offset(140, 36),
        16,
        Paint()..color = const Color(0xFFD9D3CC),
      )
      ..drawCircle(
        const Offset(140, 164),
        16,
        Paint()..color = const Color(0xFFBDB4B0),
      );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
