import 'package:color_decoder/game/difficulty.dart';
import 'package:color_decoder/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';

// Guards the tier boundaries (off-by-one at each tier's last level) and the
// ramp order: under-square lights first, then colours grow, then the free row
// goes, then repeats come.
void main() {
  Tier tier(int level) => Difficulty.forLevel(level).tier;
  const firsts = [1, 21, 31, 41, 51, 61, 76];

  test('tier boundaries', () {
    expect([tier(1), tier(20)], [Tier.beginner, Tier.beginner]);
    expect([tier(21), tier(30)], [Tier.easy, Tier.easy]);
    expect([tier(31), tier(40)], [Tier.normal, Tier.normal]);
    expect([tier(41), tier(50)], [Tier.hard, Tier.hard]);
    expect([tier(51), tier(60)], [Tier.expert, Tier.expert]);
    expect([tier(61), tier(75)], [Tier.master, Tier.master]);
    expect([tier(76), tier(999)], [Tier.legend, Tier.legend]);
  });

  test('ramp order', () {
    final d = firsts.map(Difficulty.forLevel).toList();
    expect(d.map((x) => x.slotLights), [
      true, false, false, false, false, false, false, //
    ]);
    expect(d.map((x) => x.colorCount), [4, 4, 5, 6, 7, 7, 7]);
    expect(d.map((x) => x.freeRow), [
      true, true, true, true, true, false, false, //
    ]);
    expect(d.map((x) => x.allowRepeats), [
      false, false, false, false, false, false, true, //
    ]);
  });

  test('tier start and next tier start', () {
    expect([Difficulty.tierStart(1), Difficulty.nextTierStart(1)], [1, 21]);
    expect([Difficulty.tierStart(20), Difficulty.nextTierStart(20)], [1, 21]);
    expect([Difficulty.tierStart(21), Difficulty.nextTierStart(21)], [21, 31]);
    expect([Difficulty.tierStart(75), Difficulty.nextTierStart(75)], [61, 76]);
    expect(
      [Difficulty.tierStart(76), Difficulty.nextTierStart(76)],
      [76, null],
    );
  });

  test('no tier asks for more colours than the palette has', () {
    for (final level in firsts) {
      expect(
        Difficulty.forLevel(level).colorCount,
        lessThanOrEqualTo(AppColors.pegs.length),
      );
    }
  });
}
