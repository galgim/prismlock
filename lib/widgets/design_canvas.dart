import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Lays a screen out on a fixed-width canvas ([designWidth] units, matching
/// the mockup's phone width) and scales the whole thing to fit the device.
///
/// Why: the pixel look depends on exact proportions (pegs, wheel, board rows),
/// and designing once in mockup units then scaling is far simpler than making
/// every size responsive. On a phone the canvas fills the screen edge to edge;
/// on a short wide screen (iPad, landscape) it letterboxes with [background].
///
/// The builder receives the canvas height plus the safe-area insets already
/// converted to canvas units, so content can avoid the notch and home bar.
class DesignCanvas extends StatelessWidget {
  const DesignCanvas({
    super.key,
    required this.background,
    required this.minHeight,
    required this.builder,
  });

  static const designWidth = 282.0;

  final Color background;

  /// Smallest canvas height (excluding safe-area insets) the content needs.
  final double minHeight;

  final Widget Function(BuildContext context, EdgeInsets insets) builder;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return ColoredBox(
      color: background,
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth <= 0 || box.maxHeight <= 0) {
            return const SizedBox.shrink();
          }
          final unit = box.maxWidth / designWidth;
          final insets = EdgeInsets.only(
            top: mq.padding.top / unit,
            bottom: mq.padding.bottom / unit,
          );
          final height = math.max(
            minHeight + insets.vertical,
            box.maxHeight / unit,
          );
          // FittedBox only scales when its own size is fixed, so give it the
          // whole box; with loose constraints it shrinks to the child and
          // never scales up.
          return SizedBox(
            width: box.maxWidth,
            height: box.maxHeight,
            child: FittedBox(
              child: SizedBox(
                width: designWidth,
                height: height,
                // Geometry is fixed, so OS text scaling would overflow it.
                child: MediaQuery(
                  data: mq.copyWith(textScaler: TextScaler.noScaling),
                  child: builder(context, insets),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
