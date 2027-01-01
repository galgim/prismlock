import 'dart:math';

import 'decoder_game.dart';
import 'difficulty.dart';

/// The puzzle for [level]: always the same code and the same free first row,
/// on every device, so a level can be left and picked up again.
DecoderGame gameForLevel(int level) {
  final rules = Difficulty.forLevel(level);
  return DecoderGame(
    colorCount: rules.colorCount,
    allowRepeats: rules.allowRepeats,
    freeRow: rules.freeRow,
    random: _LevelRandom(level),
  );
}

/// Number sequence fixed by the level. Not Dart's own `Random(seed)`, whose
/// numbers may change between Dart versions and would reshuffle every level
/// in an app update. Changing anything here changes every level.
class _LevelRandom implements Random {
  _LevelRandom(int level) : _state = _salt + level {
    // Scramble first: without this, neighbouring levels follow a pattern the
    // player could spot (the first colour counted down level by level).
    for (var i = 0; i < 3; i++) {
      _state = (_state ^ (_state >> 13)) * 48271 % _mod;
    }
    _state = _state % (_mod - 1) + 1; // 0 would get stuck
  }

  /// Picked so no code repeats within 5 levels across the 4-colour tiers.
  static const _salt = 133;
  static const _mod = 2147483647;

  int _state;

  @override
  int nextInt(int max) {
    _state = _state * 48271 % _mod;
    return _state % max;
  }

  @override
  bool nextBool() => nextInt(2) == 0;

  @override
  double nextDouble() => nextInt(1 << 30) / (1 << 30);
}
