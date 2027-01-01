// Draws the store screenshots from the real game, at the exact sizes the
// stores take. Not part of the test suite; run it by hand:
//
//   flutter test tool/store_shots.dart
//
// Writes docs/store/screenshots/<device>/. JPEG, because App Store Connect
// refuses PNGs with transparency. Change the words in [_shots].
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:color_decoder/game/decoder_game.dart';
import 'package:color_decoder/game/difficulty.dart';
import 'package:color_decoder/game/levels.dart';
import 'package:color_decoder/main.dart';
import 'package:color_decoder/services/theme_setting.dart';
import 'package:color_decoder/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sizes = {
  'iphone-6.3': Size(1206, 2622), // the one App Store Connect requires
  'iphone-6.9': Size(1320, 2868),
  'ipad-13': Size(2064, 2752),
  'android': Size(1350, 2400), // Play wants 9:16
  'android-tablet': Size(1350, 2400), // used for both 7-inch and 10-inch
};

enum _Scene { menu, game, lights }

const _shots = [
  (
    file: '01-game',
    title: 'CRACK THE CODE',
    line: '4 hidden colors. 7 tries.',
    scene: _Scene.game,
    level: 47,
    dark: false,
  ),
  (
    file: '02-lights',
    title: 'READ THE LIGHTS',
    line: 'Every guess tells you more',
    scene: _Scene.lights,
    level: 1,
    dark: false,
  ),
  (
    file: '03-dark',
    title: 'PLAY IT DARK',
    line: 'Light, dark, or match your phone',
    scene: _Scene.game,
    level: 12,
    dark: true,
  ),
  (
    file: '04-harder',
    title: 'IT GETS HARDER',
    line: 'More colors, fewer hints',
    scene: _Scene.game,
    level: 68,
    dark: false,
  ),
  (
    file: '05-menu',
    title: 'TAKE YOUR TIME',
    line: 'No timer. Your game is always saved.',
    scene: _Scene.menu,
    level: 34,
    dark: false,
  ),
];

/// Every code this level could have.
List<List<int>> _allCodes(DecoderGame game) {
  var codes = <List<int>>[[]];
  for (var i = 0; i < game.codeLength; i++) {
    codes = [
      for (final code in codes)
        for (var c = 0; c < game.colorCount; c++)
          if (game.allowRepeats || !code.contains(c)) [...code, c],
    ];
  }
  return codes;
}

/// A half-played round, guessed the way a sensible player would: each guess
/// fits everything the lights have said so far. The last row is filled in but
/// not submitted, so GO is lit. Never the answer.
String _round(int level, int guesses) {
  final game = gameForLevel(level);
  final random = Random(level);
  List<int> next() {
    final wrong = [
      for (final code in _allCodes(game))
        if ('$code' != '${game.secret}' &&
            !game.guesses.any((g) => '${g.colors}' == '$code'))
          code,
    ];
    final fits = [
      for (final code in wrong)
        if (game.guesses.every(
          (g) => DecoderGame.scoreGuess(code, g.colors) == g.score,
        ))
          code,
    ];
    final from = fits.isEmpty ? wrong : fits;
    return from[random.nextInt(from.length)];
  }

  final played = <List<int>>[];
  for (var i = 0; i < guesses; i++) {
    played.add(next());
    game.submit(played.last);
  }
  return jsonEncode({
    'level': level,
    'guesses': played,
    'row': next(),
    'cursor': 3,
  });
}

Future<void> _loadFonts() async {
  final fonts = jsonDecode(await rootBundle.loadString('FontManifest.json'));
  for (final font in fonts as List) {
    final loader = FontLoader(font['family'] as String);
    for (final f in font['fonts'] as List) {
      loader.addFont(rootBundle.load(f['asset'] as String));
    }
    await loader.load();
  }
}

/// The headline over the game, on the opposite shell colour so the game stands
/// out from it.
Widget _frame(
  Size size,
  Size screen,
  String title,
  String line,
  bool dark,
  Widget game,
) {
  final u = size.height / 100;
  final ground = dark ? ShellColors.cream.body : AppColors.deck;
  final shell = dark ? ShellColors.midnight : ShellColors.cream;
  return Directionality(
    textDirection: TextDirection.ltr,
    child: ColoredBox(
      color: ground,
      child: Column(
        children: [
          SizedBox(height: u * 5),
          Text(
            title,
            style: AppText.display(
              u * 7,
              color: dark ? AppColors.deck : AppColors.title,
            ),
          ),
          SizedBox(height: u * 1.2),
          Text(
            line,
            style: AppText.label(
              u * 1.75,
              color: dark ? AppColors.deck : AppColors.ink,
            ).copyWith(letterSpacing: 0),
          ),
          SizedBox(height: u * 3.5),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: shell.edge,
                borderRadius: BorderRadius.circular(u * 3.4),
              ),
              child: Padding(
                padding: EdgeInsets.all(u * 0.5),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(u * 2.9),
                  child: AspectRatio(
                    aspectRatio: screen.width / screen.height,
                    child: FittedBox(
                      child: SizedBox.fromSize(
                        size: screen,
                        child: MediaQuery(
                          data: MediaQueryData(
                            size: screen,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: game,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: u * 4),
        ],
      ),
    ),
  );
}

const _phone = Size(393, 800);

/// The tablets: the screen the game is drawn on, and what to call it.
const _tablets = {
  'ipad-13': (screen: Size(1032, 1376), name: 'iPad'),
  'android-tablet': (screen: Size(800, 1280), name: 'tablet'),
};

void main() {
  for (final MapEntry(key: device, value: size) in _sizes.entries) {
    testWidgets(device, (tester) async {
      await tester.runAsync(_loadFonts);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      addTearDown(() => ThemeSetting.mode.value = ThemeMode.system);
      final dir = Directory('docs/store/screenshots/$device')
        ..createSync(recursive: true);

      for (final shot in _shots) {
        // Fine here: this file only ever runs under `flutter test`.
        // ignore: invalid_use_of_visible_for_testing_member
        SharedPreferences.setMockInitialValues({
          'level': shot.level,
          'best': 3,
          'round': _round(
            shot.level,
            Difficulty.forLevel(shot.level).freeRow ? 2 : 3,
          ),
        });
        ThemeSetting.mode.value = shot.dark ? ThemeMode.dark : ThemeMode.light;
        final key = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: _frame(
              size,
              _tablets[device]?.screen ?? _phone,
              shot.title,
              shot.line.replaceFirst(
                'phone',
                _tablets[device]?.name ?? 'phone',
              ),
              shot.dark,
              DecoderApp(key: UniqueKey()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        switch (shot.scene) {
          case _Scene.menu:
            break;
          case _Scene.game:
            await tester.tap(find.text('GO'));
          case _Scene.lights:
            await tester.tap(find.text('HOW TO PLAY'));
            await tester.pumpAndSettle();
            for (var i = 0; i < 2; i++) {
              await tester.tap(find.text('NEXT'));
              await tester.pumpAndSettle();
            }
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.runAsync(() async {
          final box =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await box.toImage();
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          final path = '${dir.path}/${shot.file}';
          File('$path.png').writeAsBytesSync(png!.buffer.asUint8List());
          final result = await Process.run('sips', [
            ...['-s', 'format', 'jpeg', '-s', 'formatOptions', '95'],
            ...['$path.png', '--out', '$path.jpg'],
          ]);
          expect(result.exitCode, 0, reason: '${result.stderr}');
          File('$path.png').deleteSync();
        });
      }
    });
  }
}
