# Prismlock

A pixel-art colour code-breaking game for iOS and Android, built solo in
Flutter.

<p>
  <img src="docs/store/screenshots/iphone-6.3/01-game.jpg" width="240" alt="A puzzle in progress">
  <img src="docs/store/screenshots/iphone-6.3/03-dark.jpg" width="240" alt="Dark mode">
  <img src="docs/store/screenshots/iphone-6.3/05-menu.jpg" width="240" alt="The menu">
</p>

## The game

Four colours are hidden and you have seven guesses to find them. After each
guess, a green light means a right colour in the right spot and a white light
means a right colour in the wrong spot.

Early levels put a light under every square. Later ones only give you the
counts, add more colours (up to seven), take away the free first row, and
finally let a colour appear more than once.

## Running it

```
flutter pub get
flutter run
```

Tests:

```
flutter test
```

To build for an iPhone, set your own `DEVELOPMENT_TEAM` in
`ios/Runner.xcodeproj`; it is blank here. Every build shows Google's test ads
unless it is made with `--dart-define=LIVE_ADS=true`.

## How it is put together

```
lib/
  game/       rules, difficulty, levels and saved progress; no UI code
  screens/    menu and game
  widgets/    board, colour wheel, buttons, panels
  services/   sound, ads, the No Ads purchase, theme setting
  theme/      colours and text styles
```

A few things worth knowing if you read the code:

**Levels are generated, not stored.** Each level number always produces the
same code on every device. It uses its own number sequence, because Dart's
`Random(seed)` may change between Dart versions.

**One fixed canvas.** Screens are laid out 282 units wide and scaled to the
device. Smoke tests check the layout on five screen sizes.

**Sound runs on a game audio engine.** The first version used a media player
plugin, which dropped sounds on quick taps. SoLoud mixes a fresh copy for each
play.

**No state management package.** `setState` and plain objects were enough.

More in [docs/architecture.md](docs/architecture.md) and
[docs/design.md](docs/design.md). The HTML mockups the design was chosen from
are in `docs/mockups/`.

## Support

[Support](https://galgim.github.io/prismlock/support.html) ·
[Privacy policy](https://galgim.github.io/prismlock/privacy-policy.html)
