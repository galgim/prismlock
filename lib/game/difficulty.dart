/// The difficulty tiers. The board never changes (4 slots, 7 guesses, a light
/// under each square, the 2x2 count); Beginner uses the under-square lights,
/// everything after uses the 2x2. Then the colour pool grows, the free first
/// row goes away, and finally colours can repeat.
enum Tier {
  beginner('BEGINNER', 'LIGHTS SHOW EACH SQUARE'),
  easy('EASY', 'ONLY THE 2X2 LIGHTS NOW'),
  normal('NORMAL', 'A 5TH COLOR JOINS'),
  hard('HARD', 'A 6TH COLOR JOINS'),
  expert('EXPERT', 'A 7TH COLOR JOINS'),
  master('MASTER', 'NO MORE FREE FIRST ROW'),
  legend('LEGEND', 'COLORS CAN REPEAT');

  const Tier(this.label, this.change);

  final String label;

  /// One line announcing what's new when the player reaches this tier.
  final String change;
}

/// The rules for one level.
class Difficulty {
  const Difficulty._(
    this.tier, {
    required this.colorCount,
    required this.freeRow,
    required this.allowRepeats,
    this.slotLights = false,
  });

  final Tier tier;

  /// How many colours the code is drawn from (and the wheel shows).
  final int colorCount;

  /// Whether the round starts with one random guess already played and scored.
  final bool freeRow;

  /// Whether the secret code may use a colour more than once.
  final bool allowRepeats;

  /// Whether the lights under each square are in use (else the 2x2 is).
  final bool slotLights;

  /// Last level of each tier; anything past the last is [Tier.legend].
  /// Tuning knob: adjust after playtesting.
  static const _tierEnds = {
    Tier.beginner: 20,
    Tier.easy: 30,
    Tier.normal: 40,
    Tier.hard: 50,
    Tier.expert: 60,
    Tier.master: 75,
  };

  /// First level of the tier [level] is in.
  static int tierStart(int level) {
    final i = forLevel(level).tier.index;
    return i == 0 ? 1 : _tierEnds[Tier.values[i - 1]]! + 1;
  }

  /// First level of the next tier, or null in the last tier.
  static int? nextTierStart(int level) {
    final end = _tierEnds[forLevel(level).tier];
    return end == null ? null : end + 1;
  }

  static Difficulty forLevel(int level) {
    final tier = Tier.values.firstWhere(
      (t) => level <= (_tierEnds[t] ?? level),
    );
    return switch (tier) {
      Tier.beginner => const Difficulty._(
        Tier.beginner,
        colorCount: 4,
        freeRow: true,
        allowRepeats: false,
        slotLights: true,
      ),
      Tier.easy => const Difficulty._(
        Tier.easy,
        colorCount: 4,
        freeRow: true,
        allowRepeats: false,
      ),
      Tier.normal => const Difficulty._(
        Tier.normal,
        colorCount: 5,
        freeRow: true,
        allowRepeats: false,
      ),
      Tier.hard => const Difficulty._(
        Tier.hard,
        colorCount: 6,
        freeRow: true,
        allowRepeats: false,
      ),
      Tier.expert => const Difficulty._(
        Tier.expert,
        colorCount: 7,
        freeRow: true,
        allowRepeats: false,
      ),
      Tier.master => const Difficulty._(
        Tier.master,
        colorCount: 7,
        freeRow: false,
        allowRepeats: false,
      ),
      Tier.legend => const Difficulty._(
        Tier.legend,
        colorCount: 7,
        freeRow: false,
        allowRepeats: true,
      ),
    };
  }
}
