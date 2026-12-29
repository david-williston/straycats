import 'package:flutter/material.dart';

/// The box the cat's head and its "+" are drawn in, and its size on screen.
const _box = Size(80, 72);
const catHeadSize = Size(70, 63);

/// A round button shaped like a cat's head, with a "+" in the middle. It has
/// no words on it: [label] is its tooltip and what screen readers hear.
class CatHeadButton extends StatelessWidget {
  const CatHeadButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      button: true,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        // The ripple, the shadow and the touch area all follow the head.
        child: Material(
          color: scheme.primary,
          shape: const CatHeadBorder(),
          // Enough to stand out over the cards and photos under it.
          elevation: 6,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const CatHeadBorder(),
            splashColor: scheme.onPrimary.withValues(alpha: 0.24),
            onTap: onPressed,
            child: CustomPaint(
              size: catHeadSize,
              painter: _FacePainter(scheme.onPrimary),
            ),
          ),
        ),
      ),
    );
  }
}

/// The outline of a cat's head: a round face with two ears, stretched to fill
/// its box.
class CatHeadBorder extends ShapeBorder {
  const CatHeadBorder();

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final sx = rect.width / _box.width;
    final sy = rect.height / _box.height;
    double x(double v) => rect.left + v * sx;
    double y(double v) => rect.top + v * sy;
    final path = Path()..moveTo(x(10), y(12));
    void line(double px, double py) => path.lineTo(x(px), y(py));
    void curve(double cx, double cy, double px, double py) =>
        path.quadraticBezierTo(x(cx), y(cy), x(px), y(py));
    // The left ear's tip, the top of the head and the right ear's tip.
    curve(10, -1, 20, 5);
    line(29, 15);
    curve(31, 17.5, 35, 16.5);
    curve(40, 15.5, 45, 16.5);
    curve(49, 17.5, 51, 15);
    line(60, 5);
    curve(70, -1, 70, 12);
    // Down to the full right cheek, round the chin and up the left one.
    line(73, 32);
    curve(82, 54, 66, 64);
    curve(56, 70, 40, 70);
    curve(24, 70, 14, 64);
    curve(-2, 54, 7, 32);
    return path..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}

/// A thin outline round the head, and the "+" on the face, a little below the
/// middle of the box.
class _FacePainter extends CustomPainter {
  const _FacePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawPath(
        const CatHeadBorder().getOuterPath(Offset.zero & size),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      )
      ..scale(size.width / _box.width, size.height / _box.height)
      ..drawLine(const Offset(40, 31), const Offset(40, 53), paint)
      ..drawLine(const Offset(29, 42), const Offset(51, 42), paint);
  }

  @override
  bool shouldRepaint(_FacePainter old) => old.color != color;
}
