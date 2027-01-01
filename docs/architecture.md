# Architecture

Written from the code; if this and the source disagree, the source wins.

## Layout

- `lib/game/`: rules and state with no Flutter imports. `DecoderGame` holds
  the secret, the guesses and the status; `scoreGuess` (counts) and
  `slotLights` (per square) are the scoring functions. `Difficulty` maps a
  level to its tier's rules. `Progress` holds level and best score.
- `lib/services/sfx.dart`: sound effects.
- `lib/screens/`: `MenuScreen`, `GameScreen`.
- `lib/widgets/`: pixel primitives (`pixel.dart`), `PixelButton`, `Board`,
  `ControlDeck` + `ColorWheel`, `OverlayPanel`, `DesignCanvas`.
- `lib/theme/app_theme.dart`: the single source for colours and text.

## Rules

Difficulty tiers (`Difficulty.forLevel`). The board never changes: 4 slots,
7 guesses, and both indicators on every row (a light under each square and
the 2x2 count). The one not in use is drawn greyed out (`lightInactive`).

| Levels | Tier | Indicator | Colours | Free first row | Repeats |
|---|---|---|---|---|---|
| 1-20 | Beginner | under each square | 4 | yes | no |
| 21-30 | Easy | 2x2 | 4 | yes | no |
| 31-40 | Normal | 2x2 | 5 | yes | no |
| 41-50 | Hard | 2x2 | 6 | yes | no |
| 51-60 | Expert | 2x2 | 7 | yes | no |
| 61-75 | Master | 2x2 | 7 | no | no |
| 76+ | Legend | 2x2 | 7 | no | yes |

Under-square lights: green right spot, white in the code but wrong spot, off
not in the code (`slotLights`, always consistent with `scoreGuess`).

Levels are set: `gameForLevel` (`levels.dart`) gives each level number one
fixed code and free row, the same on every device. It uses its own number
sequence, not Dart's `Random(seed)`, which may change between Dart versions.
`levels_test.dart` pins some codes; changing the sequence or a tier's rules
changes players' levels.

The free row is a guess played and scored at round start; it is never
the answer and counts as guess 1 of 7. A lost level retries the same code, so
the lose panel doesn't show it. Tier ends live in `_tierEnds`.

- Code: 4 colours from the tier's pool, distinct below Legend. Guesses may
  repeat colours.
- 7 guesses. Scoring is standard code-breaker: each secret peg earns at most
  one light, exact matches first. Lights are aggregated (2x2 grid, greens
  first) and do not say which slot earned them.
- `submit` ignores malformed guesses and anything after the round ends, so a
  double tap can't corrupt the board.

## Input model

Rolling the wheel paints the selected slot; tapping it does nothing. L/R wraps around the row; an empty slot
stays blank when you land on it, a filled slot turns the wheel to match.
Tapping a slot selects it. GO enables once all four slots are filled.

The wheel uses stock `FixedExtentScrollPhysics`. Slowed physics (drag ×0.6,
fling ×0.3) was tried on device and reverted: stock felt better.

The wheel is Flutter's `ListWheelScrollView` with a looping delegate and the
3D curve flattened (huge `diameterRatio`), so snapping, flinging and looping
come for free.

## State

`setState`, plus one `ValueNotifier` (`ThemeSetting.mode`) because the theme is
set on the menu but applied at the app root. `Progress` is a plain object owned by `MenuScreen` and passed
to `GameScreen`. Overlays (pause, result, help) are drawn inside the scaled
canvas rather than as routes, so they scale with the screen.

## Persistence

`shared_preferences` holds `level`, `best` and `round` (the unfinished round
as JSON: level, the player's guesses, the row being filled, the cursor), read
by `Progress.load()` when the menu opens. A win writes level and best. The
round is saved after each guess, on leaving the game and when the app is
hidden, and cleared on a win or loss; `GameScreen` replays it onto the level's
puzzle and drops it if it doesn't fit. Load falls
back to a fresh start on any error or junk value; a failed save is logged,
never thrown.

## Sound

`Sfx` plays through SoLoud (`flutter_soloud`), a game audio engine that keeps
clips decoded in memory and mixes a fresh copy per play. It replaced
audioplayers, whose iOS side is a media player: it rewinds a clip after each
play, and taps during the rewind came out silent.

SoLoud stops the audio output after 500 ms of quiet, so `Sfx` loops a clip at
zero volume while the app is on screen; otherwise a tap after a pause is late.
`AppDelegate.swift` sets the iOS session to ambient: sounds mix with other
apps' music and follow the silent switch.

Buttons click on touch-down and play a key-up sound on lifting, through
`PressSounds` (raw touches), because `onTapDown` can be held back 100 ms. The action still fires on letting go.

The wheel plays `tick.wav` once per colour while it rolls, but not when
changing slot jumps it to that slot's colour (the haptic fires for both). An
earlier tick glitched on fast spins with audioplayers, so test fast spins on a
device after changing it. Every call
swallows failures; sound off is saved in shared_preferences. `click.wav`,
`release.wav` and `tick.wav` are trimmed from Pixabay recordings (sources in
`tool/make_sfx.py`); the rest come from `tool/make_sfx.py`.

## Ads

`Ads` shows one full-screen ad after every third level, on NEXT LEVEL; never
during a puzzle, and no banners. The next level is set up first and the ad
covers it, so a stuck ad can't block play. Consent is checked at each launch;
where the law requires it, settings shows AD PRIVACY. Every failure means no ad.

**Store builds need `--dart-define=LIVE_ADS=true`**, on both platforms. Without
it the app shows Google's test ads, which is what every other build should do.

## No Ads

One-time purchase, product `no_ads` ($1.99) on both stores, adapted from Triset.
`NoAds` keeps a saved flag; owners get no ads and no consent question. Offered
in settings (with the restore link Apple requires) and on the win panel only
when an ad is loaded and comes next. The price shown comes from the store.

## Web pages

The privacy policy and support pages are in `docs/store/`. The live copies are
at the root of the public repo `galgim/prismlock`, next to a copy of the app's
code; change both together and don't move them, the app links there. Settings links to the privacy policy, which Apple requires.

## App ID and signing

`com.claeekim.prismlock` on both platforms. The Dart package is still
`color_decoder`; players never see it. Android release builds are signed with
the upload key in `android/keystore/` using `android/key.properties`. Both are
git-ignored, so back them up; without them builds use the debug key, which
Play rejects.

## Dependencies

- `shared_preferences`: saves level, best, the unfinished round, sound and theme.
- `flutter_soloud`: sound effects (4.x; 5.3+ needs Dart 3.13).
- `in_app_purchase`: the No Ads purchase.
- `url_launcher`: opens the privacy policy from settings.
- `google_mobile_ads`: ads and the consent form.
- `cupertino_icons` (template default) and `flutter_lints`.

Fonts are bundled under `assets/fonts/` with their OFL licences, registered
in `main.dart`.

## Tests

- `decoder_game_test.dart`: scoring edge cases (repeated colours), win/lose,
  input validation.
- `screens_smoke_test.dart`: menu and game render without overflow on five
  device sizes with real safe-area insets, the canvas actually scales up,
  and a row can be filled and submitted.
- `difficulty_test.dart`: tier boundaries and ramp order.
- `levels_test.dart`: levels stay the same, follow their tier, no patterns.
- `sfx_test.dart`: rate gate, sound calls safe before init.
- `progress_test.dart`: saves survive a reload, best only improves, junk
  values fall back to defaults.
- `format_test.dart`: fails on unformatted Dart files.
