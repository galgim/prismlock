import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/sfx.dart';
import '../theme/app_theme.dart';
import 'pixel.dart';
import 'pixel_button.dart';

/// The L/R shoulder buttons that move the cursor between slots.
class ShoulderButtons extends StatelessWidget {
  const ShoulderButtons({
    super.key,
    required this.onLeft,
    required this.onRight,
  });

  final VoidCallback? onLeft;
  final VoidCallback? onRight;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _Shoulder(left: true, onTap: onLeft),
        _Shoulder(left: false, onTap: onRight),
      ],
    ),
  );
}

/// The swipe wheel that picks a colour, and GO, which submits the row.
class ControlDeck extends StatelessWidget {
  const ControlDeck({
    super.key,
    required this.wheel,
    required this.colorCount,
    required this.onWheelStep,
    required this.onColorChanged,
    required this.onSubmit,
  });

  final FixedExtentScrollController wheel;
  final int colorCount;

  /// Step the wheel one colour (-1 up, +1 down) from the arrow taps.
  final ValueChanged<int>? onWheelStep;
  final ValueChanged<int> onColorChanged;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        ColorWheel(
          controller: wheel,
          colorCount: colorCount,
          onChanged: onColorChanged,
          onStep: onWheelStep,
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PixelButton(
              color: AppColors.go,
              width: 88,
              height: 88,
              circle: true,
              smooth: true,
              label: 'GO',
              labelSize: 18,
              haptic: HapticFeedback.mediumImpact,
              // The game screen plays go / win / lose on letting go.
              releaseSound: false,
              onTap: onSubmit,
            ),
            const SizedBox(height: 8),
            Text('SUBMIT', style: AppText.label(9, color: context.shell.print)),
          ],
        ),
      ],
    );
  }
}

class _Shoulder extends StatelessWidget {
  const _Shoulder({required this.left, required this.onTap});

  final bool left;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final arrow = PixelArrow(
      size: 10,
      color: AppColors.ink,
      quarterTurns: left ? 0 : 2,
    );
    final text = Text(left ? 'L' : 'R', style: AppText.display(20));
    return PixelButton(
      color: AppColors.button,
      width: 96,
      height: 30,
      smooth: true,
      label: left ? 'Previous slot' : 'Next slot',
      onTap: onTap,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: left
            ? [arrow, const SizedBox(width: 8), text]
            : [text, const SizedBox(width: 8), arrow],
      ),
    );
  }
}

/// Vertical colour reel. Swipe up/down to roll colours through the yellow
/// window; it loops, so every colour is at most 3 steps away. Built on
/// Flutter's ListWheelScrollView (snapping and looping come for free), with
/// the 3D curve flattened so it reads as a pixel drum.
class ColorWheel extends StatelessWidget {
  const ColorWheel({
    super.key,
    required this.controller,
    required this.colorCount,
    required this.onChanged,
    required this.onStep,
  });

  static const itemExtent = 36.0;

  final FixedExtentScrollController controller;

  /// How many colours the wheel cycles through (6, or 7 on expert).
  final int colorCount;
  final ValueChanged<int> onChanged;
  final ValueChanged<int>? onStep;

  @override
  Widget build(BuildContext context) {
    const fade = Color(0xD911142A), half = Color(0x8011142A);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _stepArrow(context, -1),
        const SizedBox(height: 2),
        Semantics(
          label: 'Colour wheel, swipe up or down',
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: context.shell.bezel,
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 74,
                height: 116,
                color: AppColors.slotShadow,
                child: Stack(
                  children: [
                    ListWheelScrollView.useDelegate(
                      controller: controller,
                      itemExtent: itemExtent,
                      diameterRatio: 1000,
                      perspective: 0.0001,
                      physics: const FixedExtentScrollPhysics(),
                      onSelectedItemChanged: (i) {
                        HapticFeedback.selectionClick();
                        // Changing slot jumps the wheel to that slot's
                        // colour; only a wheel that is rolling ticks.
                        if (controller.position.isScrollingNotifier.value) {
                          Sfx.tick();
                        }
                        onChanged(i % colorCount);
                      },
                      childDelegate: ListWheelChildLoopingListDelegate(
                        children: [
                          for (final c in AppColors.pegs.take(colorCount))
                            Center(
                              child: PixelBlock(
                                color: c,
                                width: 54,
                                height: 30,
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Stepped shading top and bottom: the drum curving away.
                    const IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              fade,
                              fade,
                              half,
                              half,
                              Colors.transparent,
                              Colors.transparent,
                              half,
                              half,
                              fade,
                              fade,
                            ],
                            stops: [
                              0,
                              .12,
                              .12,
                              .26,
                              .26,
                              .74,
                              .74,
                              .88,
                              .88,
                              1,
                            ],
                          ),
                        ),
                        child: SizedBox.expand(),
                      ),
                    ),
                    Center(
                      child: IgnorePointer(
                        child: Container(
                          width: 68,
                          height: 40,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: AppColors.accent,
                              width: 3,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 2),
        _stepArrow(context, 1),
        const SizedBox(height: 4),
        Text('SWIPE', style: AppText.label(9, color: context.shell.print)),
      ],
    );
  }

  // The little arrows double as tap targets for one-step moves.
  Widget _stepArrow(BuildContext context, int dir) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onStep == null ? null : () => onStep!(dir),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: PixelArrow(
          size: 10,
          color: context.shell.print,
          quarterTurns: dir < 0 ? 1 : 3,
        ),
      ),
    );
  }
}
