import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A centred panel over a dark scrim, drawn inside the design canvas so
/// it scales with the rest of the screen. Used for pause and results.
class OverlayPanel extends StatelessWidget {
  const OverlayPanel({
    super.key,
    required this.title,
    required this.children,
    this.titleColor,
  });

  final String title;

  /// Defaults to the shell's text colour.
  final Color? titleColor;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // The opaque detector swallows taps so nothing behind the scrim (the
    // wheel, GO) reacts while a panel is open.
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {},
        child: ColoredBox(
          color: const Color(0xB3000000),
          child: Center(
            child: Container(
              width: 236,
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
              decoration: BoxDecoration(
                // A card of the same plastic as the handheld.
                color: context.shell.body,
                border: Border.all(color: context.shell.edge, width: 4),
                boxShadow: [
                  BoxShadow(
                    color: context.shell.shadow,
                    offset: const Offset(0, 6),
                  ),
                ],
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: AppText.display(
                      32,
                      color: titleColor ?? context.shell.text,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
