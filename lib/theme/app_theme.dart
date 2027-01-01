import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Every colour in the app. Values come from the chosen mockup
/// (docs/mockups/controls_v5.html, option a). Kept as one class so a second
/// palette (the pastel option) can replace it later without touching screens.
abstract final class AppColors {
  static const panel = Color(0xFF2B3160);
  static const edge = Color(0xFF11142A);
  // Sockets sit on the dark screen navy ([deck]), so they're a step lighter
  // than it, with a near-black shadow.
  static const slot = Color(0xFF22263F);
  static const slotShadow = Color(0xFF07080F);
  static const ink = Color(0xFFF4F4F4);
  static const muted = Color(0xFF9AA3D8);
  static const title = Color(0xFFFFD23F);
  static const accent = Color(0xFFFFD23F);
  static const hitExact = Color(0xFF38E54D);
  static const hitMisplaced = Color(0xFFF4F4F4);

  /// An indicator that isn't in use at this level: a flat grey, lighter than
  /// an unlit light, so it reads as switched off rather than as "no match".
  static const lightInactive = Color(0xFF3A3D4C);

  // Arcade control deck.
  static const deck = Color(0xFF12152B);
  static const deckEdge = Color(0xFF3C4485);
  static const button = Color(0xFF3F7DE8);
  static const go = Color(0xFFE83B3B);

  /// Peg colours, indexed by the ints in DecoderGame: red, orange, yellow,
  /// green, blue, purple, and pink (the 7th, expert tier only).
  static const pegs = [
    Color(0xFFE83B3B),
    Color(0xFFF2911B),
    Color(0xFFF9D923),
    Color(0xFF3BB54A),
    Color(0xFF3F7DE8),
    Color(0xFFA74BD9),
    Color(0xFFFF6EC7),
  ];
}

/// The handheld's body and what's printed on it: the only colours that differ
/// between light (cream) and dark (midnight). Follows the phone's setting; read
/// it with `context.shell`. Pegs, lights and the screen are in [AppColors].
class ShellColors extends ThemeExtension<ShellColors> {
  const ShellColors({
    required this.body,
    required this.text,
    required this.print,
    required this.key,
    required this.keyText,
    required this.disabledText,
    required this.bezel,
    required this.shadow,
    required this.win,
    required this.edge,
    required this.statusBar,
  });

  static const cream = ShellColors(
    body: Color(0xFFE4DFD2),
    text: AppColors.deck,
    print: Color(0xFF7A7464),
    key: Color(0xFFB9B3A4),
    keyText: Color(0xFF7A7464),
    disabledText: AppColors.ink,
    bezel: Color(0xFF33333D),
    shadow: Color(0x40000000),
    win: Color(0xFF23883A), // the light green is unreadable on cream
    edge: Color(0xFFB9B3A4),
    statusBar: SystemUiOverlayStyle.dark,
  );

  static const midnight = ShellColors(
    body: Color(0xFF262C52),
    text: AppColors.ink,
    print: Color(0xFFA9B1E0),
    key: Color(0xFF434B82),
    keyText: Color(0xFFD5DAF5),
    disabledText: AppColors.muted,
    bezel: Color(0xFF0A0C1A),
    shadow: Color(0x73000000),
    win: AppColors.hitExact,
    edge: Color(0xFF5660A3),
    statusBar: SystemUiOverlayStyle.light,
  );

  final Color body;

  /// Titles and body text on the shell.
  final Color text;

  /// Small printed labels.
  final Color print;

  /// Grey keys: pause, and any key that's disabled.
  final Color key;
  final Color keyText;
  final Color disabledText;

  /// Frame around the dark screens.
  final Color bezel;
  final Color shadow;

  /// "CRACKED!" on the win panel.
  final Color win;

  /// Border of pop-up panels.
  final Color edge;

  /// Status-bar icons that read on [body].
  final SystemUiOverlayStyle statusBar;

  @override
  ShellColors copyWith() => this;

  // Switches in one step: no in-between colours to check for contrast.
  @override
  ShellColors lerp(ShellColors? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

extension ShellContext on BuildContext {
  ShellColors get shell =>
      Theme.of(this).extension<ShellColors>() ?? ShellColors.cream;
}

/// Text styles. Both fonts are bundled (assets/fonts, OFL licence). The system
/// fallback keeps non-Latin text from rendering as empty boxes.
abstract final class AppText {
  static const _fallback = ['Menlo', 'Roboto Mono', 'monospace'];

  /// Chunky 8-bit font for titles, labels and buttons.
  static TextStyle head(double size, {Color color = AppColors.ink}) =>
      TextStyle(
        fontFamily: 'PressStart2P',
        fontFamilyFallback: _fallback,
        fontSize: size,
        color: color,
        height: 1.2,
        letterSpacing: size * 0.08,
      );

  /// Big pixel display font for the menu title and key labels.
  static TextStyle display(double size, {Color color = AppColors.ink}) =>
      TextStyle(
        fontFamily: 'Jersey10',
        fontFamilyFallback: _fallback,
        fontSize: size,
        color: color,
        height: 0.9,
      );

  /// Small spaced-out caps for the menu's printed labels.
  static TextStyle label(double size, {Color color = AppColors.muted}) =>
      TextStyle(
        fontFamily: 'SpaceGrotesk',
        fontFamilyFallback: const ['Helvetica Neue', 'Roboto', 'sans-serif'],
        fontWeight: FontWeight.w700,
        fontSize: size,
        color: color,
        letterSpacing: 2,
      );

  /// Taller terminal font for body text and numbers.
  static TextStyle body(double size, {Color color = AppColors.ink}) =>
      TextStyle(
        fontFamily: 'VT323',
        fontFamilyFallback: _fallback,
        fontSize: size,
        color: color,
        height: 1.1,
      );
}
