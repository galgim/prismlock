import 'package:flutter/material.dart';

import '../game/decoder_game.dart';
import '../theme/app_theme.dart';
import 'pixel.dart';
import 'pixel_button.dart';

/// Board geometry (canvas units). Squares were shrunk from 28 to make room
/// for the light under each one while keeping even gaps between columns.
const _slotSize = 24.0;
const _slotGap = 16.0;
const _barWidth = 18.0;
const _barHeight = 3.0;
const _barGap = 3.0; // just under the selected square's outline

/// Row height leaves more space below a bar than above it, so each bar reads
/// as belonging to the square above it, not the next row's.
const _rowHeight = 35.0;

/// The 7-row guess board. Every row has both indicators: a light under each
/// square and the 2x2 count. The one not in use at this level is drawn
/// greyed out, so the board's shape never changes between levels.
class Board extends StatelessWidget {
  const Board({
    super.key,
    required this.game,
    required this.currentRow,
    required this.cursor,
    required this.onSlotTap,
    required this.slotLights,
  });

  final DecoderGame game;

  /// Colours placed so far in the row being built (null = empty).
  final List<int?> currentRow;
  final int cursor;
  final ValueChanged<int> onSlotTap;

  /// True: the under-square lights are in use and the 2x2 is greyed out.
  /// False: the reverse.
  final bool slotLights;

  @override
  Widget build(BuildContext context) {
    final playing = game.status == GameStatus.playing;
    // The handheld's screen, matching the menu: dark bezel, bigger rounded
    // bottom-right corner, same dark navy inside.
    return Container(
      width: 262,
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      decoration: BoxDecoration(
        color: AppColors.deck,
        border: Border.all(color: context.shell.bezel, width: 6),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(12),
          topRight: Radius.circular(12),
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        children: [
          for (var i = 0; i < game.maxGuesses; i++)
            if (i < game.guesses.length)
              _Row(
                number: i + 1,
                colors: game.guesses[i].colors,
                guess: game.guesses[i],
                slotLights: slotLights,
              )
            else if (i == game.guesses.length && playing)
              _Row(
                number: i + 1,
                colors: currentRow,
                slotLights: slotLights,
                current: true,
                cursor: cursor,
                onSlotTap: onSlotTap,
              )
            else
              _Row(
                number: i + 1,
                colors: List.filled(game.codeLength, null),
                slotLights: slotLights,
              ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.number,
    required this.colors,
    required this.slotLights,
    this.guess,
    this.current = false,
    this.cursor = -1,
    this.onSlotTap,
  });

  final int number;
  final List<int?> colors;
  final bool slotLights;

  /// The scored guess, or null for the row being built and empty rows.
  final Guess? guess;
  final bool current;
  final int cursor;
  final ValueChanged<int>? onSlotTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _rowHeight,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        children: [
          SizedBox(
            width: 14,
            child: Text(
              '$number',
              style: AppText.head(8, color: AppColors.muted),
            ),
          ),
          for (var i = 0; i < colors.length; i++) ...[
            SizedBox(width: i == 0 ? 10 : _slotGap),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _slot(i),
                const SizedBox(height: _barGap),
                _bar(i),
              ],
            ),
          ],
          const Spacer(),
          _Lights(
            score: guess?.score,
            count: colors.length,
            active: !slotLights,
          ),
        ],
      ),
    );
  }

  /// The light under square [i]: green right spot, white wrong spot, off not
  /// in the code. Greyed out when the 2x2 is the indicator in use.
  Widget _bar(int i) {
    final light = guess?.lights[i];
    return Container(
      width: _barWidth,
      height: _barHeight,
      color: !slotLights
          ? AppColors.lightInactive
          : switch (light) {
              Light.exact => AppColors.hitExact,
              Light.misplaced => AppColors.hitMisplaced,
              Light.none || null => AppColors.slot,
            },
    );
  }

  Widget _slot(int i) {
    final color = colors[i];
    Widget slot = color == null
        ? const PixelSocket(
            width: _slotSize,
            height: _slotSize,
            color: AppColors.slot,
            shadow: AppColors.slotShadow,
          )
        : PixelBlock(
            color: AppColors.pegs[color],
            width: _slotSize,
            height: _slotSize,
            bevel: 4,
          );
    if (!current) return slot;

    final selected = i == cursor;
    slot = SizedBox(
      width: _slotSize,
      height: _slotSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Shown at full strength: a faded preview made orange read as
          // brown, which is a real problem in a colour game.
          slot,
          if (selected)
            Positioned(
              left: -3,
              top: -3,
              right: -3,
              bottom: -3,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.accent, width: 2),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: 'Slot ${i + 1}',
      child: PressSounds(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onSlotTap?.call(i),
          child: slot,
        ),
      ),
    );
  }
}

/// The 2x2 lights: green per exact peg, white per misplaced peg, greens
/// first. Order says nothing about which slot earned which light. Greyed out
/// (and never lit) when the under-square lights are the indicator in use.
class _Lights extends StatelessWidget {
  const _Lights({
    required this.score,
    required this.count,
    required this.active,
  });

  final Score? score;
  final int count;
  final bool active;

  @override
  Widget build(BuildContext context) {
    Color colorAt(int i) {
      final s = score;
      if (!active) return AppColors.lightInactive;
      if (s == null) return AppColors.slot;
      if (i < s.exact) return AppColors.hitExact;
      if (i < s.exact + s.misplaced) return AppColors.hitMisplaced;
      return AppColors.slot;
    }

    Widget light(int i) => Container(width: 9, height: 9, color: colorAt(i));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < (count + 1) ~/ 2; r++) ...[
          if (r > 0) const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              light(r * 2),
              const SizedBox(width: 4),
              light(r * 2 + 1),
            ],
          ),
        ],
      ],
    );
  }
}
