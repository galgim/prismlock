import 'package:color_decoder/game/decoder_game.dart';
import 'package:color_decoder/game/levels.dart';
import 'package:flutter_test/flutter_test.dart';

// Levels are set: the same number must always give the same puzzle, or a
// saved round would come back scored against a different code.
void main() {
  test('levels never change (pinned codes)', () {
    // If this fails, every player's levels just changed. Don't re-pin it
    // unless that is the point.
    expect(
      [
        for (final l in [1, 2, 21, 31, 41, 51, 61, 76, 500])
          gameForLevel(l).secret.join(),
      ],
      ['1032', '2130', '2130', '0341', '5130', '6510', '6240', '2433', '6601'],
    );
    expect(gameForLevel(1).guesses.single.colors.join(), '0123');
  });

  test('every level is playable and follows its tier', () {
    for (var l = 1; l <= 300; l++) {
      final g = gameForLevel(l);
      expect(g.status, GameStatus.playing, reason: 'level $l');
      expect(g.guesses.length, l <= 60 ? 1 : 0, reason: 'level $l');
      if (l < 76) expect(g.secret.toSet().length, 4, reason: 'level $l');
    }
  });

  test('no code repeats within 5 levels in the 4-colour tiers', () {
    final codes = [for (var l = 1; l <= 30; l++) gameForLevel(l).secret.join()];
    for (var i = 0; i < codes.length; i++) {
      expect(codes.skip(i + 1).take(5), isNot(contains(codes[i])));
    }
  });

  test('neighbouring levels follow no pattern', () {
    // How far the first colour moves from one level to the next, 0-6.
    final steps = List.filled(7, 0);
    for (var l = 51; l <= 750; l++) {
      final move = gameForLevel(l + 1).secret[0] - gameForLevel(l).secret[0];
      steps[move % 7]++;
    }
    expect(steps.every((n) => n > 60 && n < 140), isTrue, reason: '$steps');
  });

  test('every colour gets used about equally', () {
    final uses = List.filled(7, 0);
    for (var l = 51; l <= 750; l++) {
      for (final c in gameForLevel(l).secret) {
        uses[c]++;
      }
    }
    // 700 codes x 4 squares / 7 colours = 400 each.
    expect(uses.every((n) => n > 320 && n < 480), isTrue, reason: '$uses');
  });
}
