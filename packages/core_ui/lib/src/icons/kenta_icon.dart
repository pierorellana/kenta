import 'package:flutter/widgets.dart';
import 'package:path_drawing/path_drawing.dart';

/// The icons of the prototype, drawn from its own SVG path data so they look
/// the same on every platform. They are decorative: the button or row that
/// holds them provides the semantic label.
enum KentaIcon {
  wifiOff(24, 24, 2, [
    _Stroke('M5 12.5a10 10 0 0114 0M8.5 16a5 5 0 017 0'),
    _Dot(12, 19.5, 1),
    _Stroke('M3 3l18 18'),
  ]),
  people(24, 24, 2, [
    _Circle(9, 8, 3.5),
    _Stroke('M3 20a6 6 0 0112 0'),
    _Stroke('M17 5.5a3 3 0 010 5.5M21 20a5 5 0 00-3-4.6'),
  ]),
  coin(24, 24, 2, [
    _Circle(12, 12, 9),
    _Stroke(
      'M12 7v10M9.5 9.5c0-1 1-1.7 2.5-1.7s2.5.7 2.5 1.7-1 1.5-2.5 1.9-2.5.9-2.5 1.9 1 1.7 2.5 1.7 2.5-.7 2.5-1.7',
    ),
  ]),
  lock(24, 24, 2.4, [_Rect(5, 11, 14, 9, 2), _Stroke('M8 11V8a4 4 0 018 0v3')]),
  check(24, 24, 2.6, [_Stroke('M5 12.5l4.5 4.5L19 7')]),
  plus(24, 24, 2.4, [_Stroke('M12 5v14M5 12h14')]),
  close(24, 24, 2.6, [_Stroke('M6 6l12 12M18 6L6 18')]),
  share(24, 24, 2.2, [
    _Stroke('M12 15V3M8 7l4-4 4 4'),
    _Stroke('M5 12v7a2 2 0 002 2h10a2 2 0 002-2v-7'),
  ]),
  more(24, 24, 2, [_Dot(5.5, 12, 1.8), _Dot(12, 12, 1.8), _Dot(18.5, 12, 1.8)]),
  camera(24, 24, 2, [
    _Stroke(
      'M4 8a2 2 0 012-2h2l1.5-2h5L16 6h2a2 2 0 012 2v9a2 2 0 01-2 2H6a2 2 0 01-2-2z',
    ),
    _Circle(12, 12.5, 3.5),
  ]),
  receipt(24, 24, 2, [
    _Stroke('M6 3h12v18l-3-2-3 2-3-2-3 2z'),
    _Stroke('M9.5 8h5M9.5 12h5'),
  ]),
  balance(24, 24, 2.2, [
    _Stroke('M4 8h14M14 4l4 4-4 4'),
    _Stroke('M20 16H6M10 12l-4 4 4 4'),
  ]),
  // A gear for Ajustes (the old sliders looked like "filters").
  gear(24, 24, 2, [
    _Stroke(
      'M12.22 2h-.44a2 2 0 00-2 2v.18a2 2 0 01-1 1.73l-.43.25a2 2 0 01-2 0l-.15-.08a2 2 0 00-2.73.73l-.22.38a2 2 0 00.73 2.73l.15.1a2 2 0 011 1.72v.51a2 2 0 01-1 1.74l-.15.09a2 2 0 00-.73 2.73l.22.38a2 2 0 002.73.73l.15-.08a2 2 0 012 0l.43.25a2 2 0 011 1.73V20a2 2 0 002 2h.44a2 2 0 002-2v-.18a2 2 0 011-1.73l.43-.25a2 2 0 012 0l.15.08a2 2 0 002.73-.73l.22-.39a2 2 0 00-.73-2.73l-.15-.08a2 2 0 01-1-1.74v-.5a2 2 0 011-1.74l.15-.09a2 2 0 00.73-2.73l-.22-.38a2 2 0 00-2.73-.73l-.15.08a2 2 0 01-2 0l-.43-.25a2 2 0 01-1-1.73V4a2 2 0 00-2-2z',
    ),
    _Circle(12, 12, 3),
  ]),
  // A bell for "Recordar" (it used the share arrow, which means "send out").
  bell(24, 24, 2, [
    _Stroke('M6 8a6 6 0 0112 0c0 7 3 9 3 9H3s3-2 3-9'),
    _Stroke('M10.3 21a1.94 1.94 0 003.4 0'),
  ]),
  // A shield with a tick: "no accounts, your data stays with you".
  shield(24, 24, 2, [
    _Stroke('M12 3l8 3v6c0 4.5-3.2 8-8 9-4.8-1-8-4.5-8-9V6z'),
    _Stroke('M9 12l2 2 4-4'),
  ]),
  // Pro benefits: one picture for each, instead of the same tick four times.
  layers(24, 24, 2, [
    _Stroke('M12 3l9 5-9 5-9-5z'),
    _Stroke('M3 12.5l9 5 9-5'),
    _Stroke('M3 17l9 5 9-5'),
  ]),
  document(24, 24, 2, [
    _Stroke('M6 3h8l4 4v14H6z'),
    _Stroke('M14 3v4h4'),
    _Stroke('M9 12h6M9 16h6'),
  ]),
  sparkle(24, 24, 2, [
    _Stroke('M11 3l1.9 5.1L18 10l-5.1 1.9L11 17l-1.9-5.1L4 10l5.1-1.9z'),
    _Stroke('M19 15v5M16.5 17.5h5'),
  ]),
  infinity(24, 24, 2.2, [
    _Stroke(
      'M12 12c-2-2.5-3.5-4-5.5-4a4 4 0 000 8c2 0 3.5-1.5 5.5-4zm0 0c2 2.5 3.5 4 5.5 4a4 4 0 000-8c-2 0-3.5 1.5-5.5 4z',
    ),
  ]),
  back(12, 20, 2.4, [_Stroke('M10 2L2 10l8 8')]),
  chevronRight(10, 16, 2, [_Stroke('M2 2l6 6-6 6')]);

  const KentaIcon(this.width, this.height, this.strokeWidth, this._ops);

  /// Size of the SVG viewBox.
  final double width;
  final double height;
  final double strokeWidth;
  final List<_Op> _ops;

  /// Natural aspect ratio (width / height).
  double get aspectRatio => width / height;
}

/// Draws a [KentaIcon] with [color], [size] being the height of the box (the
/// width follows the icon's aspect ratio unless [width] is given).
class KentaIconView extends StatelessWidget {
  const KentaIconView(
    this.icon, {
    required this.color,
    this.size = 22,
    this.width,
    this.strokeWidth,
    super.key,
  });

  final KentaIcon icon;
  final Color color;

  /// Height in logical pixels.
  final double size;

  /// Width; by default `size * icon.aspectRatio`.
  final double? width;

  /// Overrides the icon's own stroke width (in viewBox units).
  final double? strokeWidth;

  @override
  Widget build(BuildContext context) {
    final w = width ?? size * icon.aspectRatio;
    return ExcludeSemantics(
      child: SizedBox(
        width: w,
        height: size,
        child: CustomPaint(painter: _IconPainter(icon, color, strokeWidth)),
      ),
    );
  }
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.icon, this.color, this.strokeWidth);

  final KentaIcon icon;
  final Color color;
  final double? strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / icon.width, size.height / icon.height);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth ?? icon.strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color
      ..isAntiAlias = true;
    final fill = Paint()
      ..style = PaintingStyle.fill
      ..color = color
      ..isAntiAlias = true;
    for (final op in icon._ops) {
      op.paint(canvas, stroke, fill);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_IconPainter old) =>
      old.icon != icon || old.color != color || old.strokeWidth != strokeWidth;
}

sealed class _Op {
  const _Op();
  void paint(Canvas canvas, Paint stroke, Paint fill);
}

class _Stroke extends _Op {
  const _Stroke(this.data);
  final String data;
  @override
  void paint(Canvas canvas, Paint stroke, Paint fill) =>
      canvas.drawPath(parseSvgPathData(data), stroke);
}

class _Circle extends _Op {
  const _Circle(this.cx, this.cy, this.r);
  final double cx;
  final double cy;
  final double r;
  @override
  void paint(Canvas canvas, Paint stroke, Paint fill) =>
      canvas.drawCircle(Offset(cx, cy), r, stroke);
}

class _Dot extends _Circle {
  const _Dot(super.cx, super.cy, super.r);
  @override
  void paint(Canvas canvas, Paint stroke, Paint fill) =>
      canvas.drawCircle(Offset(cx, cy), r, fill);
}

class _Rect extends _Op {
  const _Rect(this.x, this.y, this.w, this.h, this.rx);
  final double x;
  final double y;
  final double w;
  final double h;
  final double rx;
  @override
  void paint(Canvas canvas, Paint stroke, Paint fill) => canvas.drawRRect(
    RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(rx)),
    stroke,
  );
}
