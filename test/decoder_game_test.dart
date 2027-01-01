import 'dart:math';

import 'package:color_decoder/game/decoder_game.dart';
import 'package:flutter_test/flutter_test.dart';

// Guards the scoring rules. The classic bug is double-counting: a guess with
// repeated colours earning more lights than the code has pegs of that colour.
// The free first row must never be the answer, and per-slot lights must
// always agree with the aggregate score.
void main() {
  Score score(List<int> s, List<int> g) => DecoderGame.scoreGuess(s, g);

  test('all exact', () {
    expect(score([0, 1, 2, 3], [0, 1, 2, 3]), const Score(4, 0));
  });

  test('all misplaced', () {
    expect(score([0, 1, 2, 3], [3, 2, 1, 0]), const Score(0, 4));
  });

  test('nothing matches', () {
    expect(score([0, 1, 2, 3], [4, 5, 4, 5]), const Score(0, 0));
  });

  test('repeated guess colour counts once per secret peg', () {
    expect(score([0, 1, 2, 3], [0, 0, 0, 0]), const Score(1, 0));
    expect(score([0, 1, 2, 3], [1, 1, 4, 4]), const Score(1, 0));
    expect(score([0, 1, 2, 3], [4, 0, 0, 4]), const Score(0, 1));
  });

  test('exact match is not also counted as misplaced', () {
    expect(score([0, 1, 2, 3], [0, 0, 5, 5]), const Score(1, 0));
  });

  test('mockup example rows score as drawn', () {
    // Secret red blue yellow green (0 4 2 3), colours r o y g b p = 0..5.
    const secret = [0, 4, 2, 3];
    expect(score(secret, [0, 0, 5, 1]), const Score(1, 0));
    expect(score(secret, [0, 2, 4, 5]), const Score(1, 2));
    expect(score(secret, [0, 4, 3, 2]), const Score(2, 2));
  });

  test('win on exact guess, then further submits are ignored', () {
    final g = DecoderGame(secret: [0, 1, 2, 3]);
    g.submit([0, 1, 2, 3]);
    expect(g.status, GameStatus.won);
    expect(g.submit([0, 1, 2, 3]), isNull);
    expect(g.guesses.length, 1);
  });

  test('lose after maxGuesses misses', () {
    final g = DecoderGame(secret: [0, 1, 2, 3]);
    for (var i = 0; i < 7; i++) {
      expect(g.status, GameStatus.playing);
      g.submit([5, 5, 5, 5]);
    }
    expect(g.status, GameStatus.lost);
    expect(g.submit([0, 1, 2, 3]), isNull);
  });

  test('winning on the last guess is a win, not a loss', () {
    final g = DecoderGame(secret: [0, 1, 2, 3]);
    for (var i = 0; i < 6; i++) {
      g.submit([5, 5, 5, 5]);
    }
    g.submit([0, 1, 2, 3]);
    expect(g.status, GameStatus.won);
  });

  test('malformed guesses are rejected without recording', () {
    final g = DecoderGame(secret: [0, 1, 2, 3]);
    expect(g.submit([0, 1, 2]), isNull);
    expect(g.submit([0, 1, 2, 6]), isNull);
    expect(g.submit([0, 1, 2, -1]), isNull);
    expect(g.guesses, isEmpty);
  });

  test('random secret has distinct, in-range colours', () {
    for (var seed = 0; seed < 200; seed++) {
      final s = DecoderGame(random: Random(seed)).secret;
      expect(s.length, 4);
      expect(s.toSet().length, 4);
      expect(s.every((c) => c >= 0 && c < 6), isTrue);
    }
  });

  test('invalid fixed secret throws', () {
    expect(() => DecoderGame(secret: [0, 1, 2]), throwsArgumentError);
    expect(() => DecoderGame(secret: [0, 1, 2, 9]), throwsArgumentError);
  });

  test('free row: one wrong, scored guess is already on the board', () {
    for (var seed = 0; seed < 300; seed++) {
      final g = DecoderGame(colorCount: 4, freeRow: true, random: Random(seed));
      expect(g.guesses.length, 1);
      expect(g.status, GameStatus.playing); // never the answer
      final free = g.guesses.single;
      expect(free.colors.toSet().length, 4); // follows the no-repeat rule
      expect(free.score, DecoderGame.scoreGuess(g.secret, free.colors));
    }
  });

  test('free row counts toward the 7 guesses', () {
    final g = DecoderGame(colorCount: 4, freeRow: true, random: Random(1));
    for (var i = 0; i < 6 && g.status == GameStatus.playing; i++) {
      g.submit(g.guesses.first.colors); // known-wrong guess
    }
    expect(g.status, GameStatus.lost);
    expect(g.guesses.length, 7);
  });

  group('per-slot lights', () {
    List<Light> lights(List<int> s, List<int> g) =>
        DecoderGame.slotLights(s, g);
    const e = Light.exact, m = Light.misplaced, n = Light.none;

    test('positions are marked individually', () {
      expect(lights([0, 1, 2, 3], [0, 2, 5, 3]), [e, m, n, e]);
    });

    test('repeated guess colour lights only as many slots as the code has', () {
      expect(lights([0, 1, 2, 3], [1, 1, 1, 1]), [n, e, n, n]);
      expect(lights([0, 1, 2, 3], [1, 5, 1, 5]), [m, n, n, n]);
    });

    test('code with repeats', () {
      expect(lights([0, 0, 1, 1], [1, 0, 0, 2]), [m, e, m, n]);
    });

    test('always agrees with scoreGuess', () {
      final r = Random(7);
      for (var i = 0; i < 2000; i++) {
        final s = List.generate(4, (_) => r.nextInt(7));
        final g = List.generate(4, (_) => r.nextInt(7));
        final l = lights(s, g);
        final score = DecoderGame.scoreGuess(s, g);
        expect(l.where((x) => x == e).length, score.exact);
        expect(l.where((x) => x == m).length, score.misplaced);
      }
    });

    test('submit records lights with the guess', () {
      final g = DecoderGame(secret: [0, 1, 2, 3]);
      g.submit([0, 2, 5, 3]);
      expect(g.guesses.single.lights, [e, m, n, e]);
    });
  });

  test('allowRepeats draws in-range codes that sometimes repeat', () {
    var sawRepeat = false;
    for (var seed = 0; seed < 200; seed++) {
      final s = DecoderGame(
        colorCount: 7,
        allowRepeats: true,
        random: Random(seed),
      ).secret;
      expect(s.every((c) => c >= 0 && c < 7), isTrue);
      if (s.toSet().length < 4) sawRepeat = true;
    }
    expect(sawRepeat, isTrue);
  });
}
