import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/sfx.dart';
import '../theme/app_theme.dart';
import 'pixel.dart';

/// Plays the key-down sound the moment a finger lands on [child] and the
/// key-up sound when it lifts. Uses raw touches, not onTapDown: Flutter can
/// hold that back 100 ms while it decides between a tap and a scroll.
class PressSounds extends StatelessWidget {
  const PressSounds({
    super.key,
    required this.child,
    this.releaseSound = true,
    this.onDown,
    this.onUp,
  });

  final Widget child;
  final bool releaseSound;
  final VoidCallback? onDown;
  final VoidCallback? onUp;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) {
      Sfx.click();
      onDown?.call();
    },
    onPointerUp: (_) {
      if (releaseSound) Sfx.release();
      onUp?.call();
    },
    onPointerCancel: (_) => onUp?.call(),
    child: child,
  );
}

/// A raised pixel button that sinks while pressed and gives a light haptic
/// tap. Pass null [onTap] to show it disabled (dimmed, untappable).
class PixelButton extends StatefulWidget {
  const PixelButton({
    super.key,
    required this.color,
    required this.width,
    required this.height,
    required this.onTap,
    this.label,
    this.child,
    this.labelSize = 10,
    this.circle = false,
    this.smooth = false,
    this.bevel = 4,
    this.haptic = HapticFeedback.lightImpact,
    this.releaseSound = true,
  });

  final Color color;
  final double width;
  final double height;
  final VoidCallback? onTap;
  final String? label;
  final Widget? child;
  final double labelSize;
  final bool circle;

  /// Smooth rounded face with a drop shadow (the handheld look) instead of
  /// the stepped pixel block.
  final bool smooth;
  final double bevel;
  final Future<void> Function() haptic;

  /// False for buttons whose action plays its own sound on letting go.
  final bool releaseSound;

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  Widget? _content() =>
      widget.child ??
      (widget.label == null
          ? null
          : Text(
              widget.label!,
              style: widget.smooth
                  ? AppText.display(
                      widget.labelSize * 2,
                      color: widget.onTap == null
                          ? context.shell.disabledText
                          : AppColors.ink,
                    )
                  : AppText.head(widget.labelSize),
              textAlign: TextAlign.center,
            ));

  Widget _pixelFace() => PixelBlock(
    color: widget.color,
    width: widget.width,
    height: widget.height,
    circle: widget.circle,
    bevel: _down ? widget.bevel / 2 : widget.bevel,
    child: _content(),
  );

  // The shadow shortens as the button sinks, so it reads as pressed in.
  Widget _smoothFace(Widget? child) => Container(
    width: widget.width,
    height: widget.height,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: widget.onTap == null ? context.shell.key : widget.color,
      shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: widget.circle
          ? null
          : BorderRadius.circular(widget.height / 4),
      boxShadow: [
        BoxShadow(
          color: context.shell.shadow,
          offset: Offset(0, _down ? 2 : 5),
        ),
      ],
    ),
    child: child,
  );

  bool _down = false;

  void _set(bool down) {
    if (_down != down && mounted) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: Opacity(
        // Smooth buttons go grey instead: a faded red on cream read as pink.
        opacity: enabled || widget.smooth ? 1 : 0.4,
        child: Transform.translate(
          offset: Offset(0, _down ? (widget.smooth ? 3 : 2) : 0),
          child: widget.smooth ? _smoothFace(_content()) : _pixelFace(),
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: enabled
          ? PressSounds(
              releaseSound: widget.releaseSound,
              onDown: () {
                widget.haptic();
                _set(true);
              },
              onUp: () => _set(false),
              child: button,
            )
          : button,
    );
  }
}

/// Small label chip used in headers (level, pause).
class PixelChip extends StatelessWidget {
  const PixelChip(this.text, {super.key, this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final chip = ClipPath(
      clipper: const PixelCornerClipper(3),
      child: Container(
        color: AppColors.panel,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Text(text, style: AppText.head(8, color: AppColors.muted)),
      ),
    );
    if (onTap == null) return chip;
    // Padding widens the tap target beyond the small visible chip.
    return PressSounds(
      onDown: HapticFeedback.lightImpact,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(6), child: chip),
      ),
    );
  }
}
