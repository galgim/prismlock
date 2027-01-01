import 'package:color_decoder/services/ads.dart';
import 'package:color_decoder/services/no_ads.dart';
import 'package:color_decoder/game/decoder_game.dart';
import 'package:color_decoder/main.dart';
import 'package:color_decoder/screens/game_screen.dart';
import 'package:color_decoder/screens/menu_screen.dart';
import 'package:color_decoder/game/progress.dart';
import 'package:color_decoder/theme/app_theme.dart';
import 'package:color_decoder/services/sfx.dart';
import 'package:color_decoder/services/theme_setting.dart';
import 'package:color_decoder/widgets/board.dart';
import 'package:color_decoder/widgets/how_to_play.dart';
import 'package:color_decoder/widgets/overlay_panel.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Guards against layout overflow (the yellow-black stripes) on phone sizes
// from the smallest iPhone SE to a large iPad, and against the input flow
// breaking: a fresh row must be submittable after visiting all four slots.
// Also guards the canvas actually scaling up: it once rendered at mockup size
// in the top-left corner of a real phone and every overflow check still
// passed.
// Loads a bundled font into the test engine. Without this, tests draw text in
// a placeholder font where every letter is a wide block, so overflow checks
// would measure the wrong thing.
Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  await (FontLoader(
    family,
  )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
}

void main() {
  setUpAll(() async {
    await _loadFont('PressStart2P', 'assets/fonts/PressStart2P-Regular.ttf');
    await _loadFont('VT323', 'assets/fonts/VT323-Regular.ttf');
    await _loadFont('Jersey10', 'assets/fonts/Jersey10-Regular.ttf');
    await _loadFont('SpaceGrotesk', 'assets/fonts/SpaceGrotesk-Bold.ttf');
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const sizes = {
    'iPhone SE': Size(320, 568),
    'iPhone 16': Size(393, 852),
    'iPhone 16 Pro Max': Size(440, 956),
    'Pixel 7': Size(412, 915),
    'iPad': Size(820, 1180),
  };

  for (final entry in sizes.entries) {
    testWidgets('menu and game render on ${entry.key}', (tester) async {
      tester.view.physicalSize = entry.value * 3;
      tester.view.devicePixelRatio = 3;
      // Real safe-area insets (notch + home bar): without them the layout
      // looked like it fit while a real iPhone 16 letterboxed.
      final (top, bottom) = switch (entry.key) {
        'iPhone SE' => (20.0, 0.0),
        'iPad' => (24.0, 20.0),
        'Pixel 7' => (24.0, 24.0),
        _ => (59.0, 34.0),
      };
      tester.view.padding = FakeViewPadding(top: top * 3, bottom: bottom * 3);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const DecoderApp());
      expect(find.text('PRISMLOCK'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Panels must dim the whole screen, with no bright strips at the sides.
      if (entry.key != 'iPhone SE' && entry.key != 'iPad') {
        await tester.tap(find.byIcon(Icons.settings));
        await tester.pumpAndSettle();
        final panel = tester.getRect(find.byType(OverlayPanel));
        expect(panel.left, lessThanOrEqualTo(0.01));
        expect(panel.right, greaterThanOrEqualTo(entry.value.width - 0.01));
        await tester.tap(find.text('DONE'));
        await tester.pumpAndSettle();
      }

      await tester.tap(find.text('GO')); // the menu's PLAY key
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      expect(find.text('GO'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Tall phones are width-limited, so the board spans ~93% of the screen.
      // The short iPhone SE (~76%) and iPad (~62%) are height-limited and
      // letterbox. The old bug gave 262 wide everywhere.
      final minShare = switch (entry.key) {
        'iPad' => 0.6,
        'iPhone SE' => 0.7,
        _ => 0.85,
      };
      final board = tester.getRect(find.byType(Board));
      expect(board.width, greaterThan(entry.value.width * minShare));
    });
  }

  testWidgets('new slots start blank; filling all four enables GO', (
    tester,
  ) async {
    final progress = Progress();
    await tester.pumpWidget(MaterialApp(home: GameScreen(progress: progress)));

    final state = tester.state(find.byType(GameScreen));
    DecoderGame game() => (state as dynamic).debugGame as DecoderGame;
    List<int?> row() => (state as dynamic).debugRow as List<int?>;

    // Level 1 starts with the free row already played.
    expect(game().guesses.length, 1);
    final start = game().guesses.length;

    // Every slot starts blank, so GO does nothing yet.
    expect(row(), [null, null, null, null]);
    await tester.tap(find.text('GO'));
    await tester.pump();
    expect(game().guesses.length, start);

    for (var i = 0; i < 4; i++) {
      // Moving to the next slot must not carry the wheel colour over.
      expect(row()[i], isNull);
      // A tap on the wheel does nothing; rolling it fills the slot.
      await tester.tap(find.byType(ListWheelScrollView));
      await tester.pumpAndSettle();
      expect(row()[i], isNull);
      await tester.drag(find.byType(ListWheelScrollView), const Offset(0, -60));
      await tester.pumpAndSettle();
      expect(row()[i], isNotNull);
      if (i < 3) {
        await tester.tap(find.text('R'));
        await tester.pump();
      }
    }
    await tester.tap(find.text('GO'));
    await tester.pump();
    expect(game().guesses.length, start + 1);
    expect(row(), [null, null, null, null]);
  });

  testWidgets('how to play: NEXT, swipe and SKIP work on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: MenuScreen()));
    Future<void> tap(String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await tap('HOW TO PLAY');
    expect(find.text('CRACK THE CODE'), findsOneWidget);
    await tap('NEXT');
    expect(find.text('SWIPE, MOVE, GO'), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(-200, 0), 800);
    await tester.pumpAndSettle();
    expect(find.text('READ THE LIGHTS'), findsOneWidget);
    await tap('NEXT');
    expect(find.text('LEVEL 21 AND UP'), findsOneWidget);
    await tap('GOT IT');
    expect(find.byType(HowToPlay), findsNothing);

    // Reopening starts from the first card, and SKIP leaves early.
    await tap('HOW TO PLAY');
    expect(find.text('CRACK THE CODE'), findsOneWidget);
    await tap('SKIP');
    expect(find.byType(HowToPlay), findsNothing);
  });

  testWidgets('dark mode follows the phone, live, in every place', (
    tester,
  ) async {
    final platform = tester.platformDispatcher;
    addTearDown(platform.clearPlatformBrightnessTestValue);
    Color? body() =>
        tester.widget<Scaffold>(find.byType(Scaffold).last).backgroundColor;

    platform.platformBrightnessTestValue = Brightness.light;
    await tester.pumpWidget(const DecoderApp());
    await tester.pumpAndSettle();
    expect(body(), ShellColors.cream.body);

    platform.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(body(), ShellColors.midnight.body);

    // Switching mid-round must recolour the game without restarting it.
    await tester.tap(find.text('GO'));
    await tester.pumpAndSettle();
    final state = tester.state(find.byType(GameScreen));
    expect(body(), ShellColors.midnight.body);
    platform.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(body(), ShellColors.cream.body);
    expect(tester.state(find.byType(GameScreen)), same(state));
  });

  testWidgets('a round left part-way is still there after a restart', (
    tester,
  ) async {
    dynamic state() => tester.state(find.byType(GameScreen));
    Future<void> tap(String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    Future<void> roll() async {
      await tester.drag(find.byType(ListWheelScrollView), const Offset(0, -60));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(const DecoderApp());
    await tester.pumpAndSettle();
    await tap('GO');
    // One wrong guess (all one colour), then two slots of the next row.
    (state().debugRow as List<int?>).fillRange(0, 4, 1);
    await tap('R');
    await tap('GO');
    await roll();
    await tap('R');
    await roll();
    final guesses = [
      for (final g in (state().debugGame as DecoderGame).guesses) g.colors,
    ];
    final secret = (state().debugGame as DecoderGame).secret;
    final row = [...state().debugRow as List<int?>];
    expect(guesses.length, 2);
    expect(row.whereType<int>().length, 2);
    await tap('II');
    await tap('MENU');

    // A new app that reads only what was saved on the device.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const DecoderApp());
    await tester.pumpAndSettle();
    await tap('GO');
    final game = state().debugGame as DecoderGame;
    expect([for (final g in game.guesses) g.colors], guesses);
    expect(game.secret, secret);
    expect(state().debugRow, row);
    // The wheel sits on the selected slot's colour: one roll moves on from it.
    await roll();
    expect((state().debugRow as List<int?>)[1], isNot(row[1]));
  });

  testWidgets('a round is saved when the app is hidden', (tester) async {
    final progress = Progress();
    await tester.pumpWidget(MaterialApp(home: GameScreen(progress: progress)));
    await tester.drag(find.byType(ListWheelScrollView), const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(progress.round, isNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    expect(progress.round!.row.first, isNotNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  });

  testWidgets('a saved round that does not fit starts the level fresh', (
    tester,
  ) async {
    final progress = Progress(
      round: const SavedRound(
        guesses: [
          [1, 1, 1, 1],
          [9, 9, 9, 9],
        ],
        row: [0, null, null, null],
        cursor: 0,
      ),
    );
    await tester.pumpWidget(MaterialApp(home: GameScreen(progress: progress)));
    final dynamic state = tester.state(find.byType(GameScreen));
    expect((state.debugGame as DecoderGame).guesses.length, 1);
    expect(state.debugRow, [null, null, null, null]);
  });

  testWidgets('losing keeps the code hidden and retries the same one', (
    tester,
  ) async {
    final progress = Progress();
    await tester.pumpWidget(MaterialApp(home: GameScreen(progress: progress)));
    final dynamic state = tester.state(find.byType(GameScreen));
    final secret = (state.debugGame as DecoderGame).secret;
    while ((state.debugGame as DecoderGame).status == GameStatus.playing) {
      (state.debugRow as List<int?>).fillRange(0, 4, 1);
      await tester.tap(find.text('R'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('GO'));
      await tester.pumpAndSettle();
    }
    expect(find.text('OUT OF STEPS'), findsOneWidget);
    expect(find.text('THE CODE WAS'), findsNothing);
    expect(progress.round, isNull);
    await tester.tap(find.text('TRY AGAIN'));
    await tester.pumpAndSettle();
    expect((state.debugGame as DecoderGame).secret, secret);
    expect((state.debugGame as DecoderGame).guesses.length, 1);
  });

  testWidgets(
    'settings: theme overrides the phone, sound switches, both save',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568) * 3;
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      addTearDown(() => ThemeSetting.mode.value = ThemeMode.system);
      addTearDown(() => Sfx.setSoundOn(true));
      Color? body() =>
          tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor;
      Future<void> tap(String text) async {
        await tester.tap(find.text(text));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await tester.pumpWidget(const DecoderApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();
      await tap('DARK');
      expect(body(), ShellColors.midnight.body);
      await tap('OFF');
      expect(Sfx.soundOn, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('sfx_on'), isFalse);

      // A restart brings the saved theme back.
      ThemeSetting.mode.value = ThemeMode.system;
      await ThemeSetting.load();
      expect(ThemeSetting.mode.value, ThemeMode.dark);
      await tester.pumpAndSettle();

      await tap('LIGHT');
      expect(body(), ShellColors.cream.body);
      await tap('SYSTEM');
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(body(), ShellColors.midnight.body);

      // With every optional row showing, the panel still fits this phone.
      Ads.privacyOptionsRequired = true;
      addTearDown(() => Ads.privacyOptionsRequired = false);
      NoAds.instance.message = 'NO PURCHASE FOUND';
      addTearDown(() => NoAds.instance.message = null);
      await tap('SYSTEM');
      expect(find.text('AD PRIVACY'), findsOneWidget);
      expect(tester.getRect(find.text('SETTINGS').last).top, greaterThan(0));
      expect(tester.getRect(find.text('PRIVACY POLICY')).bottom, lessThan(568));

      await tap('DONE');
      expect(find.text('THEME'), findsNothing);
    },
  );
}
