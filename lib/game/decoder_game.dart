import 'dart:math';

/// Score for one guess: how many pegs are the right colour in the right spot
/// ([exact], shown as green lights) and how many are the right colour in the
/// wrong spot ([misplaced], shown as white lights).
class Score {
  const Score(this.exact, this.misplaced);
  final int exact;
  final int misplaced;

  @override
  bool operator ==(Object other) =>
      other is Score && other.exact == exact && other.misplaced == misplaced;

  @override
  int get hashCode => Object.hash(exact, misplaced);

  @override
  String toString() => 'Score($exact exact, $misplaced misplaced)';
}

/// What one slot's own light shows (levels 1-20).
enum Light { exact, misplaced, none }

/// A submitted guess, its score, and the per-slot lights (the same
/// information, tied to positions).
class Guess {
  const Guess(this.colors, this.score, this.lights);
  final List<int> colors;
  final Score score;
  final List<Light> lights;
}

enum GameStatus { playing, won, lost }

/// The rules of one round, with no Flutter imports so it can be unit tested.
///
/// Colours are plain ints `0..colorCount-1`; the UI maps them to paint.
class DecoderGame {
  /// Starts a round. Pass [secret] to fix the code (tests); otherwise a random
  /// code of [codeLength] colours is drawn, distinct unless [allowRepeats].
  /// With [freeRow], one random wrong guess is played and scored up front.
  factory DecoderGame({
    int codeLength = 4,
    int colorCount = 6,
    int maxGuesses = 7,
    bool allowRepeats = false,
    bool freeRow = false,
    List<int>? secret,
    Random? random,
  }) {
    final rng = random ?? Random();
    final code =
        secret ?? _randomCode(codeLength, colorCount, allowRepeats, rng);
    if (code.length != codeLength ||
        code.any((c) => c < 0 || c >= colorCount)) {
      throw ArgumentError.value(secret, 'secret', 'invalid code');
    }
    final game = DecoderGame._(
      codeLength: codeLength,
      colorCount: colorCount,
      maxGuesses: maxGuesses,
      allowRepeats: allowRepeats,
      secret: List.unmodifiable(code),
    );
    if (freeRow) {
      // Never hand out the answer: redraw until the guess is wrong. Always
      // terminates, since even 4 colours have 24 possible codes.
      List<int> guess;
      do {
        guess = _randomCode(codeLength, colorCount, allowRepeats, rng);
      } while (_sameCode(guess, game.secret));
      game.submit(guess);
    }
    return game;
  }

  DecoderGame._({
    required this.codeLength,
    required this.colorCount,
    required this.maxGuesses,
    required this.allowRepeats,
    required this.secret,
  });

  static bool _sameCode(List<int> a, List<int> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  final int codeLength;
  final int colorCount;
  final int maxGuesses;
  final bool allowRepeats;
  final List<int> secret;
  final List<Guess> guesses = [];

  GameStatus get status {
    if (guesses.isNotEmpty && guesses.last.score.exact == codeLength) {
      return GameStatus.won;
    }
    return guesses.length >= maxGuesses ? GameStatus.lost : GameStatus.playing;
  }

  /// Scores and records [colors]. Returns null (and records nothing) if the
  /// round is over or the guess is malformed, so a double-tap can't corrupt
  /// the board.
  Score? submit(List<int> colors) {
    if (status != GameStatus.playing ||
        colors.length != codeLength ||
        colors.any((c) => c < 0 || c >= colorCount)) {
      return null;
    }
    final score = scoreGuess(secret, colors);
    final lights = slotLights(secret, colors);
    guesses.add(
      Guess(List.unmodifiable(colors), score, List.unmodifiable(lights)),
    );
    return score;
  }

  /// Standard code-breaker scoring. Each secret peg can earn at most one light,
  /// so a guess of four reds against one red in the code scores one light, not
  /// four.
  static Score scoreGuess(List<int> secret, List<int> guess) {
    var exact = 0;
    final secretLeft = <int, int>{};
    final guessLeft = <int, int>{};
    for (var i = 0; i < secret.length; i++) {
      if (secret[i] == guess[i]) {
        exact++;
      } else {
        secretLeft.update(secret[i], (n) => n + 1, ifAbsent: () => 1);
        guessLeft.update(guess[i], (n) => n + 1, ifAbsent: () => 1);
      }
    }
    var misplaced = 0;
    guessLeft.forEach(
      (color, n) => misplaced += min(n, secretLeft[color] ?? 0),
    );
    return Score(exact, misplaced);
  }

  /// Per-slot lights. Exact matches first; then, left to right, a slot is
  /// misplaced only while the code still has an unclaimed peg of that colour,
  /// so the counts always agree with [scoreGuess].
  static List<Light> slotLights(List<int> secret, List<int> guess) {
    final lights = List.filled(guess.length, Light.none);
    final left = <int, int>{};
    for (var i = 0; i < secret.length; i++) {
      if (secret[i] == guess[i]) {
        lights[i] = Light.exact;
      } else {
        left.update(secret[i], (n) => n + 1, ifAbsent: () => 1);
      }
    }
    for (var i = 0; i < guess.length; i++) {
      if (lights[i] == Light.exact) continue;
      final n = left[guess[i]] ?? 0;
      if (n > 0) {
        lights[i] = Light.misplaced;
        left[guess[i]] = n - 1;
      }
    }
    return lights;
  }

  static List<int> _randomCode(
    int length,
    int colors,
    bool allowRepeats,
    Random random,
  ) {
    if (allowRepeats) {
      return List.generate(length, (_) => random.nextInt(colors));
    }
    if (length > colors) {
      throw ArgumentError('codeLength $length > colorCount $colors');
    }
    // Not List.shuffle: set levels need the same steps in every Dart version.
    final pool = List.generate(colors, (i) => i);
    return List.generate(
      length,
      (_) => pool.removeAt(random.nextInt(pool.length)),
    );
  }
}
