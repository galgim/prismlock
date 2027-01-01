import 'package:flutter/material.dart';

/// Clips a rectangle with stepped "pixel" corners: each corner loses a
/// [step]-sized square, the way a low-res sprite would round off.
class PixelCornerClipper extends CustomClipper<Path> {
  const PixelCornerClipper(this.step);
  final double step;

  @override
  Path getClip(Size size) {
    final s = step, w = size.width, h = size.height;
    return Path()
      ..moveTo(s, 0)
      ..lineTo(w - s, 0)
      ..lineTo(w - s, s)
      ..lineTo(w, s)
      ..lineTo(w, h - s)
      ..lineTo(w - s, h - s)
      ..lineTo(w - s, h)
      ..lineTo(s, h)
      ..lineTo(s, h - s)
      ..lineTo(0, h - s)
      ..lineTo(0, s)
      ..lineTo(s, s)
      ..close();
  }

  @override
  bool shouldReclip(PixelCornerClipper old) => old.step != step;
}

/// Clips to a circle drawn on a 16x16 pixel grid, so round buttons keep the
/// stepped edge instead of a smooth curve.
class PixelCircleClipper extends CustomClipper<Path> {
  const PixelCircleClipper();

  // How many grid cells each of the top 8 rows is inset from the side.
  static const _inset = [5, 3, 2, 1, 1, 0, 0, 0];

  @override
  Path getClip(Size size) {
    final cx = size.width / 16, cy = size.height / 16;
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final inset = _inset[i < 8 ? i : 15 - i];
      path.addRect(
        Rect.fromLTRB(inset * cx, i * cy, (16 - inset) * cx, (i + 1) * cy),
      );
    }
    return path;
  }

  @override
  bool shouldReclip(PixelCircleClipper old) => false;
}

/// A solid block with a light top-left edge and dark bottom-right edge, which
/// reads as a raised pixel tile. [step] controls the corner cut; pass
/// [circle] for a round button.
class PixelBlock extends StatelessWidget {
  const PixelBlock({
    super.key,
    required this.color,
    this.width,
    this.height,
    this.step = 3,
    this.bevel = 4,
    this.circle = false,
    this.child,
  });

  final Color color;
  final double? width;
  final double? height;
  final double step;
  final double bevel;
  final bool circle;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final light = BorderSide(color: Colors.white.withAlpha(89), width: bevel);
    final dark = BorderSide(color: Colors.black.withAlpha(77), width: bevel);
    return ClipPath(
      clipper: circle
          ? const PixelCircleClipper()
          : PixelCornerClipper(step) as CustomClipper<Path>,
      child: Container(
        width: width,
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          border: bevel > 0
              ? Border(top: light, left: light, bottom: dark, right: dark)
              : null,
        ),
        child: child,
      ),
    );
  }
}

/// An empty socket: dark fill with an inner shadow on the top-left.
class PixelSocket extends StatelessWidget {
  const PixelSocket({
    super.key,
    required this.width,
    required this.height,
    required this.color,
    required this.shadow,
  });

  final double width;
  final double height;
  final Color color;
  final Color shadow;

  @override
  Widget build(BuildContext context) {
    final side = BorderSide(color: shadow, width: 3);
    return ClipPath(
      clipper: const PixelCornerClipper(3),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color,
          border: Border(top: side, left: side),
        ),
      ),
    );
  }
}

/// A small stepped pixel arrow, pointing left unless rotated by [quarterTurns].
class PixelArrow extends StatelessWidget {
  const PixelArrow({
    super.key,
    this.size = 12,
    this.color = Colors.white,
    this.quarterTurns = 0,
  });

  final double size;
  final Color color;

  /// 0 = left, 1 = up, 2 = right, 3 = down.
  final int quarterTurns;

  @override
  Widget build(BuildContext context) {
    return RotatedBox(
      quarterTurns: quarterTurns,
      child: ClipPath(
        clipper: const _ArrowClipper(),
        child: SizedBox(
          width: size,
          height: size * 7 / 6,
          child: ColoredBox(color: color),
        ),
      ),
    );
  }
}

class _ArrowClipper extends CustomClipper<Path> {
  const _ArrowClipper();

  // Four columns, each taller than the last: a stepped triangle.
  @override
  Path getClip(Size s) {
    final path = Path();
    final cw = s.width / 4, ch = s.height / 8;
    for (var col = 0; col < 4; col++) {
      final inset = (3 - col) * ch;
      path.addRect(
        Rect.fromLTRB(col * cw, inset, (col + 1) * cw, s.height - inset),
      );
    }
    return path;
  }

  @override
  bool shouldReclip(_ArrowClipper old) => false;
}
