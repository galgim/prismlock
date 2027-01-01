import 'package:color_decoder/game/progress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Guards saving level/best: a win must survive an app restart, best must only
// ever go down, and a corrupt save must not stop the game from opening.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('fresh install starts at level 1 with no best', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await Progress.load();
    expect(p.level, 1);
    expect(p.best, isNull);
  });

  test('a win is still there after reloading', () async {
    SharedPreferences.setMockInitialValues({});
    await (await Progress.load()).recordWin(4);
    final reloaded = await Progress.load();
    expect(reloaded.level, 2);
    expect(reloaded.best, 4);
  });

  test('best only improves', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await Progress.load();
    await p.recordWin(3);
    await p.recordWin(5);
    expect(p.best, 3);
    expect((await Progress.load()).best, 3);
    expect((await Progress.load()).level, 3);
  });

  test('junk values fall back to defaults', () async {
    SharedPreferences.setMockInitialValues({'level': -4, 'best': 0});
    final p = await Progress.load();
    expect(p.level, 1);
    expect(p.best, isNull);
  });

  group('unfinished round', () {
    const round = SavedRound(
      guesses: [
        [0, 1, 2, 3],
      ],
      row: [2, null, 1, null],
      cursor: 2,
    );

    test('survives a reload, and a win clears it', () async {
      SharedPreferences.setMockInitialValues({});
      final p = await Progress.load();
      await p.saveRound(round);
      final back = (await Progress.load()).round!;
      expect(back.guesses, round.guesses);
      expect(back.row, round.row);
      expect(back.cursor, 2);
      await p.recordWin(3);
      expect(p.round, isNull);
      expect((await Progress.load()).round, isNull);
    });

    test('junk or another level is ignored but the level is kept', () async {
      for (final Object bad in [
        'not json',
        '[]',
        '{"level":7}',
        '{"level":6,"guesses":[],"row":[null,null,null,null],"cursor":0}',
        5,
      ]) {
        SharedPreferences.setMockInitialValues({'level': 7, 'round': bad});
        final p = await Progress.load();
        expect((p.level, p.round), (7, null), reason: '$bad');
      }
    });
  });
}
