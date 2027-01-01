import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/decoder_game.dart';
import '../game/difficulty.dart';
import '../game/levels.dart';
import '../game/progress.dart';
import '../services/ads.dart';
import '../services/sfx.dart';
import '../theme/app_theme.dart';
import '../widgets/board.dart';
import '../widgets/control_deck.dart';
import '../widgets/design_canvas.dart';
import '../widgets/no_ads_offer.dart';
import '../widgets/overlay_panel.dart';
import '../widgets/pixel.dart';
import '../widgets/pixel_button.dart';

enum _Overlay { none, paused, won, lost }

/// One round: the board on top, the arcade control deck below.
///
/// How input works: rolling the wheel paints the selected slot. L/R moves the cursor; an empty slot
/// stays blank, a filled one turns the wheel to match. GO is enabled once all
/// four slots are filled.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.progress});

  final Progress progress;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final FixedExtentScrollController _wheel;
  late final AppLifecycleListener _lifecycle;
  late DecoderGame _game;
  late Difficulty _difficulty;
  late List<int?> _row;
  int _cursor = 0;
  int _wheelColor = 0;
  _Overlay _overlay = _Overlay.none;

  /// An ad follows the level just won. Set once per win, so the NO ADS offer
  /// doesn't pop in or out while the panel is open.
  bool _adNext = false;

  @override
  void initState() {
    super.initState();
    _newRound();
    _resumeRound();
    _wheelColor = _row[_cursor] ?? 0;
    _wheel = FixedExtentScrollController(initialItem: _wheelColor);
    // The phone may close the app any time after it's hidden.
    _lifecycle = AppLifecycleListener(onHide: _saveRound);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _wheel.dispose();
    super.dispose();
  }

  /// Lets widget tests inspect the round without exposing it to the app.
  @visibleForTesting
  DecoderGame get debugGame => _game;

  @visibleForTesting
  List<int?> get debugRow => _row;

  bool get _canPlay =>
      _overlay == _Overlay.none && _game.status == GameStatus.playing;

  void _newRound() {
    _difficulty = Difficulty.forLevel(widget.progress.level);
    _game = gameForLevel(widget.progress.level);
    _resetRow();
    _overlay = _Overlay.none;
  }

  /// Puts a round left part-way back on the board. Anything that doesn't fit
  /// this level is dropped and the level starts fresh.
  void _resumeRound() {
    final saved = widget.progress.round;
    if (saved == null) return;
    final fits =
        saved.guesses.every((g) => _game.submit(g) != null) &&
        _game.status == GameStatus.playing &&
        saved.row.length == _game.codeLength &&
        saved.row.every((c) => c == null || c >= 0 && c < _game.colorCount) &&
        saved.cursor >= 0 &&
        saved.cursor < _game.codeLength;
    if (!fits) {
      _newRound();
      return;
    }
    _row = [...saved.row];
    _cursor = saved.cursor;
  }

  void _saveRound() {
    if (_game.status != GameStatus.playing) return;
    unawaited(
      widget.progress.saveRound(
        SavedRound(
          guesses: [
            for (final g in _game.guesses.skip(_difficulty.freeRow ? 1 : 0))
              g.colors,
          ],
          row: [..._row],
          cursor: _cursor,
        ),
      ),
    );
  }

  /// NEXT LEVEL or TRY AGAIN.
  void _playAgain() {
    _newRound();
    // The wheel may have changed size (6 -> 7 colours); re-read what's in
    // its window so moving between slots turns it the right distance.
    if (_wheel.hasClients) {
      _wheelColor = _wheel.selectedItem % _game.colorCount;
    }
  }

  void _resetRow() {
    _row = List.filled(_game.codeLength, null);
    _cursor = 0;
  }

  void _onWheelColor(int color) {
    setState(() {
      _wheelColor = color;
      if (_canPlay) _row[_cursor] = color;
    });
  }

  void _stepWheel(int dir) {
    if (!_wheel.hasClients) return;
    _wheel.animateToItem(
      _wheel.selectedItem + dir,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
    );
  }

  void _moveCursor(int to) {
    final n = _game.codeLength;
    final next = (to % n + n) % n; // wraps 3 -> 0 and 0 -> 3
    final existing = _row[next];
    // An empty slot stays blank until the wheel is rolled.
    setState(() => _cursor = next);
    if (existing != null && existing != _wheelColor && _wheel.hasClients) {
      // Turn the wheel the short way round to this slot's colour. The jump
      // fires _onWheelColor, which repaints the slot with the same colour.
      final colors = _game.colorCount;
      var delta = (existing - _wheelColor) % colors;
      if (delta > colors ~/ 2) delta -= colors;
      _wheel.jumpToItem(_wheel.selectedItem + delta);
    }
  }

  void _submit() {
    if (!_canPlay || _row.contains(null)) return;
    final score = _game.submit(_row.cast<int>());
    if (score == null) return;
    setState(() {
      switch (_game.status) {
        case GameStatus.won:
          Sfx.win();
          _adNext = Ads.isNext(widget.progress.level);
          unawaited(widget.progress.recordWin(_game.guesses.length));
          _overlay = _Overlay.won;
        case GameStatus.lost:
          Sfx.lose();
          _adNext = false;
          unawaited(widget.progress.saveRound(null));
          _overlay = _Overlay.lost;
        case GameStatus.playing:
          Sfx.go();
          _resetRow();
          _saveRound();
      }
    });
  }

  /// The space between sections (header, board, L/R, wheel + GO, bottom):
  /// a small minimum plus an equal share of any spare height, so the gaps
  /// always match each other on every screen size.
  static const _gap = [SizedBox(height: 6), Spacer()];

  void _toMenu() => Navigator.of(context).maybePop();

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: context.shell.statusBar,
      child: PopScope(
        // Covers the MENU button, the back gesture and Android's back key.
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) _saveRound();
        },
        child: Scaffold(
          backgroundColor: context.shell.body,
          body: DesignCanvas(
            background: context.shell.body,
            minHeight: 543,
            builder: (context, insets) => Stack(
              children: [
                Column(
                  children: [
                    SizedBox(height: insets.top),
                    _header(),
                    const SizedBox(height: 2),
                    _stats(),
                    ..._gap,
                    Board(
                      game: _game,
                      currentRow: _row,
                      cursor: _cursor,
                      slotLights: _difficulty.slotLights,
                      onSlotTap: _moveCursor,
                    ),
                    ..._gap,
                    ShoulderButtons(
                      onLeft: _canPlay ? () => _moveCursor(_cursor - 1) : null,
                      onRight: _canPlay ? () => _moveCursor(_cursor + 1) : null,
                    ),
                    ..._gap,
                    ControlDeck(
                      wheel: _wheel,
                      colorCount: _game.colorCount,
                      onWheelStep: _canPlay ? _stepWheel : null,
                      onColorChanged: _onWheelColor,
                      onSubmit: _canPlay && !_row.contains(null)
                          ? _submit
                          : null,
                    ),
                    ..._gap,
                    SizedBox(height: insets.bottom),
                  ],
                ),
                if (_overlay != _Overlay.none) _overlayPanel(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.only(left: 14, right: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
            width: 52,
            child: Text(
              'LV ${widget.progress.level}',
              style: AppText.label(10, color: context.shell.print),
            ),
          ),
          Text(
            'PRISMLOCK',
            style: AppText.display(32, color: context.shell.text),
          ),
          SizedBox(
            width: 52,
            child: Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: PixelButton(
                  color: context.shell.key,
                  width: 36,
                  height: 26,
                  smooth: true,
                  label: 'Pause',
                  onTap: _canPlay
                      ? () => setState(() => _overlay = _Overlay.paused)
                      : null,
                  child: Text(
                    'II',
                    style: AppText.display(20, color: context.shell.keyText),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stats() {
    final step = (_game.guesses.length + 1).clamp(1, _game.maxGuesses);
    final best = widget.progress.best;
    final muted = AppText.label(10, color: context.shell.print);
    final ink = AppText.label(10, color: context.shell.text);
    return SizedBox(
      width: 262,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text.rich(
            TextSpan(
              style: muted,
              children: [
                const TextSpan(text: 'STEP '),
                TextSpan(text: '$step', style: ink),
                TextSpan(text: '/${_game.maxGuesses}'),
              ],
            ),
          ),
          Text(_difficulty.tier.label, style: ink),
          Text.rich(
            TextSpan(
              style: muted,
              children: [
                const TextSpan(text: 'BEST '),
                TextSpan(text: best == null ? '-' : '$best', style: ink),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _overlayPanel() {
    Widget button(String label, Color color, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: PixelButton(
        color: color,
        width: 180,
        height: 40,
        label: label,
        smooth: true,
        onTap: onTap,
      ),
    );

    switch (_overlay) {
      case _Overlay.paused:
        return OverlayPanel(
          title: 'PAUSED',
          children: [
            button('RESUME', AppColors.button, () {
              setState(() => _overlay = _Overlay.none);
            }),
            button('MENU', AppColors.go, _toMenu),
          ],
        );
      case _Overlay.won:
      case _Overlay.lost:
        final won = _overlay == _Overlay.won;
        final steps = _game.guesses.length;
        // Level has already advanced on a win, so this is the next round's.
        final nextTier = Difficulty.forLevel(widget.progress.level).tier;
        return OverlayPanel(
          title: won ? 'CRACKED!' : 'OUT OF STEPS',
          titleColor: won ? context.shell.win : AppColors.go,
          children: [
            Text(
              // The code isn't shown on a loss: trying again has the same one.
              won
                  ? 'IN $steps STEP${steps == 1 ? '' : 'S'}'
                  : 'SAME CODE NEXT TRY',
              style: AppText.label(10, color: context.shell.print),
            ),
            if (won) ...[
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final c in _game.secret)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: PixelBlock(
                        color: AppColors.pegs[c],
                        width: 30,
                        height: 30,
                      ),
                    ),
                ],
              ),
            ],
            if (won && nextTier != _difficulty.tier) ...[
              const SizedBox(height: 12),
              Text(
                'NEXT: ${nextTier.label}\n${nextTier.change}',
                style: AppText.body(20, color: context.shell.text),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 8),
            button(won ? 'NEXT LEVEL' : 'TRY AGAIN', AppColors.go, () {
              setState(_playAgain);
              // The level counter has already moved on.
              if (won) unawaited(Ads.afterLevel(widget.progress.level - 1));
            }),
            button('MENU', AppColors.button, _toMenu),
            if (_adNext) const NoAdsOffer(link: true),
          ],
        );
      case _Overlay.none:
        return const SizedBox.shrink();
    }
  }
}
