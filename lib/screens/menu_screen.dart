import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/difficulty.dart';
import '../game/progress.dart';
import '../theme/app_theme.dart';
import '../widgets/design_canvas.dart';
import '../widgets/how_to_play.dart';
import '../widgets/pixel_button.dart';
import '../widgets/settings_panel.dart';
import 'game_screen.dart';

/// Title screen: play, how to play, and the current level.
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  // Starts fresh, then swaps in the saved progress once it loads (a few ms).
  Progress _progress = Progress();
  bool _showHelp = false;
  bool _showSettings = false;

  @override
  void initState() {
    super.initState();
    Progress.load().then((p) {
      if (mounted) setState(() => _progress = p);
    });
  }

  Future<void> _play() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => GameScreen(progress: _progress)),
    );
    // Level may have changed while playing.
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: context.shell.statusBar,
      child: Scaffold(
        backgroundColor: context.shell.body,
        body: DesignCanvas(
          background: context.shell.body,
          // Same as the game screen: the most an iPhone 16 can show edge to edge.
          minHeight: 543,
          builder: (context, insets) => Stack(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(18, insets.top, 18, insets.bottom),
                child: Column(
                  children: [
                    const Spacer(),
                    _screen(),
                    const SizedBox(height: 16),
                    Text(
                      'COLOR CODE PUZZLE',
                      style: AppText.label(9, color: context.shell.print),
                    ),
                    const SizedBox(height: 34),
                    _keys(),
                    const SizedBox(height: 24),
                    _HowToKeys(onTap: () => setState(() => _showHelp = true)),
                    const Spacer(),
                  ],
                ),
              ),
              if (_showHelp)
                HowToPlay(
                  insets: insets,
                  onClose: () => setState(() => _showHelp = false),
                ),
              if (_showSettings)
                SettingsPanel(
                  onClose: () => setState(() => _showSettings = false),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The handheld's screen: title, pegs, level, best and tier progress.
  Widget _screen() {
    final level = _progress.level;
    final tier = Difficulty.forLevel(level).tier;
    final start = Difficulty.tierStart(level);
    final next = Difficulty.nextTierStart(level);
    // Levels cleared in this tier; full in the last tier, which never ends.
    final progress = next == null ? 1.0 : (level - start) / (next - start);
    final dim = AppText.label(9);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 30, 18, 26),
      decoration: BoxDecoration(
        color: AppColors.deck,
        border: Border.all(color: context.shell.bezel, width: 6),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(12),
          topRight: Radius.circular(12),
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(36),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('LV $level · ${tier.label}', style: dim),
          const SizedBox(height: 18),
          // Scaled to the screen's width so the 9-letter name never wraps.
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.fitWidth,
              alignment: Alignment.centerLeft,
              child: Text(
                'PRISMLOCK',
                style: AppText.display(64, color: AppColors.title),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text('CRACK THE COLOR CODE', style: dim),
          const SizedBox(height: 18),
          Row(
            children: [
              for (final c in const [0, 4, 2, 3]) ...[
                Container(
                  width: 26,
                  height: 26,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: AppColors.pegs[c],
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(next == null ? 'TOP TIER' : 'NEXT: LV $next', style: dim),
              Text('BEST ${_progress.best ?? '-'}', style: dim),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              color: AppColors.hitExact,
              backgroundColor: AppColors.slotShadow,
            ),
          ),
        ],
      ),
    );
  }

  /// Round keys under the screen: small blue settings and big red GO, matching
  /// the GO button on the game screen.
  Widget _keys() {
    Widget key(String caption, Widget button) => Column(
      children: [
        button,
        const SizedBox(height: 8),
        Text(caption, style: AppText.label(9, color: context.shell.print)),
      ],
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        key(
          'SETTINGS',
          PixelButton(
            color: AppColors.button,
            width: 50,
            height: 50,
            circle: true,
            smooth: true,
            label: 'Settings',
            onTap: () => setState(() => _showSettings = true),
            child: const Icon(Icons.settings, size: 28, color: AppColors.ink),
          ),
        ),
        const SizedBox(width: 40),
        key(
          'PLAY',
          PixelButton(
            color: AppColors.go,
            width: 84,
            height: 84,
            circle: true,
            smooth: true,
            haptic: HapticFeedback.mediumImpact,
            onTap: _play,
            child: Text('GO', style: AppText.display(36)),
          ),
        ),
      ],
    );
  }
}

/// The handheld's two slanted keys, like START and SELECT. Together they are
/// one button that opens How to Play.
class _HowToKeys extends StatefulWidget {
  const _HowToKeys({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_HowToKeys> createState() => _HowToKeysState();
}

class _HowToKeysState extends State<_HowToKeys> {
  bool _down = false;

  Widget _bar() => Transform.rotate(
    angle: -0.38, // about -22 degrees
    child: Container(
      width: 40,
      height: 10,
      decoration: BoxDecoration(
        color: context.shell.key,
        borderRadius: BorderRadius.circular(5),
        boxShadow: [
          BoxShadow(
            color: context.shell.shadow,
            offset: Offset(0, _down ? 1 : 3),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: PressSounds(
      onDown: () {
        HapticFeedback.lightImpact();
        setState(() => _down = true);
      },
      onUp: () => setState(() => _down = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            children: [
              Transform.translate(
                offset: Offset(0, _down ? 2 : 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 14,
                  children: [_bar(), _bar()],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'HOW TO PLAY',
                style: AppText.label(9, color: context.shell.print),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
