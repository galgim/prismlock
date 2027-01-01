import 'package:flutter/material.dart';

import '../game/decoder_game.dart';
import '../theme/app_theme.dart';
import 'control_deck.dart';
import 'pixel.dart';
import 'pixel_button.dart';

/// The how-to-play screen: four cards, one idea and one picture each. Swipe or
/// tap NEXT. The pictures use the game's own widgets and scoring, so they
/// can't drift from what the player sees.
class HowToPlay extends StatefulWidget {
  const HowToPlay({super.key, required this.insets, required this.onClose});

  /// Safe-area insets in canvas units, from DesignCanvas.
  final EdgeInsets insets;
  final VoidCallback onClose;

  @override
  State<HowToPlay> createState() => _HowToPlayState();
}

class _HowToPlayState extends State<HowToPlay> {
  final _pages = PageController();
  final _wheel = FixedExtentScrollController();
  int _page = 0;

  // Red, blue, orange, green against red, yellow, green, orange: one right
  // spot, one not in the code, two wrong spots.
  static const _code = [0, 2, 3, 1];
  static const _guess = [0, 4, 1, 3];
  static final _lights = DecoderGame.slotLights(_code, _guess);

  @override
  void dispose() {
    _pages.dispose();
    _wheel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cards = [
      _card(_codePicture(), 'CRACK THE CODE', '4 hidden colors. 7 tries.'),
      _card(
        _controlsPicture(),
        'SWIPE, MOVE, GO',
        'Swipe to pick a color. L and R change slot. GO checks your guess.',
      ),
      _card(
        _lightsPicture(),
        'READ THE LIGHTS',
        'They tell you what to keep, move or drop.',
      ),
      _card(
        _countPicture(),
        'LEVEL 21 AND UP',
        'Only the 2x2 lights up. It counts matches, but not where they are.',
      ),
    ];
    final last = _page == cards.length - 1;
    return Positioned.fill(
      child: ColoredBox(
        color: context.shell.body,
        child: Padding(
          padding: EdgeInsets.only(
            top: widget.insets.top,
            bottom: widget.insets.bottom,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'HOW TO PLAY',
                style: AppText.display(32, color: context.shell.text),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 304,
                child: PageView(
                  controller: _pages,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: cards,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < cards.length; i++)
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: i == _page
                            ? context.shell.text
                            : context.shell.key,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              PixelButton(
                color: AppColors.go,
                width: 150,
                height: 40,
                smooth: true,
                label: last ? 'GOT IT' : 'NEXT',
                onTap: last
                    ? widget.onClose
                    : () => _pages.nextPage(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                      ),
              ),
              // Keeps its space on the last card so nothing shifts.
              Visibility.maintain(
                visible: !last,
                child: PressSounds(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: last ? null : widget.onClose,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
                      child: Text(
                        'SKIP',
                        style: AppText.label(9, color: context.shell.print),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(Widget picture, String title, String text) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 18),
    child: Column(
      children: [
        // Pictures are only looked at: no taps, nothing for screen readers.
        Expanded(
          child: IgnorePointer(
            child: ExcludeSemantics(child: Center(child: picture)),
          ),
        ),
        Text(title, style: AppText.display(24, color: context.shell.text)),
        const SizedBox(height: 8),
        SizedBox(
          height: 60,
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: AppText.body(18, color: context.shell.text),
          ),
        ),
      ],
    ),
  );

  /// The handheld's dark screen, as around the board.
  Widget _screen(Widget child) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.deck,
      border: Border.all(color: context.shell.bezel, width: 6),
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(12),
        topRight: Radius.circular(12),
        bottomLeft: Radius.circular(12),
        bottomRight: Radius.circular(26),
      ),
    ),
    child: child,
  );

  Widget _codePicture() => _screen(
    Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 4; i++)
          Padding(
            padding: EdgeInsets.only(left: i == 0 ? 0 : 9),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const PixelSocket(
                  width: 38,
                  height: 38,
                  color: AppColors.slot,
                  shadow: AppColors.slotShadow,
                ),
                Text('?', style: AppText.display(26, color: AppColors.muted)),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _controlsPicture() {
    Widget key(String label, double size, Color color, {bool round = false}) =>
        PixelButton(
          color: color,
          width: size,
          height: round ? size : 30,
          circle: round,
          smooth: true,
          label: label,
          labelSize: round ? 16 : 10,
          onTap: () {},
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ColorWheel(
          controller: _wheel,
          colorCount: 4,
          onChanged: (_) {},
          onStep: null,
        ),
        const SizedBox(width: 26),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                key('L', 42, AppColors.button),
                const SizedBox(width: 8),
                key('R', 42, AppColors.button),
              ],
            ),
            const SizedBox(height: 18),
            key('GO', 76, AppColors.go, round: true),
          ],
        ),
      ],
    );
  }

  static Color _lightColor(Light light) => switch (light) {
    Light.exact => AppColors.hitExact,
    Light.misplaced => AppColors.hitMisplaced,
    Light.none => AppColors.slot,
  };

  /// The example guess, with its lights on under the squares or greyed out.
  Widget _guessRow(double size, {required bool lit}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < _guess.length; i++)
        Padding(
          padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PixelBlock(
                color: AppColors.pegs[_guess[i]],
                width: size,
                height: size,
                bevel: 4,
              ),
              const SizedBox(height: 4),
              Container(
                width: size,
                height: 5,
                color: lit ? _lightColor(_lights[i]) : AppColors.lightInactive,
              ),
            ],
          ),
        ),
    ],
  );

  Widget _lightsPicture() {
    Widget meaning(Light light, String text) => Padding(
      padding: const EdgeInsets.only(top: 7),
      child: Row(
        children: [
          // On a dark chip, as on the board: a white light vanishes on cream.
          Container(
            width: 38,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.deck,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Container(
              width: 24,
              height: 6,
              decoration: BoxDecoration(
                color: _lightColor(light),
                border: light == Light.none
                    ? Border.all(color: AppColors.deckEdge)
                    : null,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Text(text, style: AppText.body(18, color: context.shell.text)),
        ],
      ),
    );
    return SizedBox(
      width: 220,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _screen(_guessRow(34, lit: true)),
          const SizedBox(height: 6),
          meaning(Light.exact, 'Right color, right spot'),
          meaning(Light.misplaced, 'Right color, wrong spot'),
          meaning(Light.none, 'Not in the code'),
        ],
      ),
    );
  }

  Widget _countPicture() {
    // Greens first, as on the board: order says nothing about position.
    final sorted = [..._lights]..sort((a, b) => a.index - b.index);
    Widget cell(int i) => Container(
      width: 14,
      height: 14,
      margin: const EdgeInsets.all(2),
      color: _lightColor(sorted[i]),
    );
    return _screen(
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _guessRow(28, lit: false),
          const SizedBox(width: 18),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(children: [cell(0), cell(1)]),
              Row(children: [cell(2), cell(3)]),
            ],
          ),
        ],
      ),
    );
  }
}
