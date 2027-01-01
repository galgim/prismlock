import 'package:flutter/widgets.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The game's sound effects, reachable from any widget.
///
/// Uses SoLoud, a game audio engine: clips stay decoded in memory and every
/// play mixes in a fresh copy, so fast taps overlap instead of fighting over
/// one player. (audioplayers uses iOS's media player, which dropped taps.)
///
/// Sound is decoration: every call swallows its own failures, so a broken
/// clip costs silence, not a crash. See tool/make_sfx.py for where the clips
/// come from. iOS mixing with other apps' music is set in AppDelegate.swift.
class Sfx {
  const Sfx._();

  static final _engine = SoLoud.instance;

  // Null until [init] loads them, so playing earlier (as in every widget
  // test) is a silent no-op.
  static AudioSource? _click, _release, _tick, _go, _win, _lose;

  static SoundHandle? _silence;
  static AppLifecycleListener? _lifecycle;

  static const _kSoundOn = 'sfx_on';
  static bool _soundOn = true;

  /// Whether sound is on; the menu toggle reads this.
  static bool get soundOn => _soundOn;

  /// Loads every clip and the saved setting. Call once from `main`; if it
  /// fails or never runs, the play methods do nothing.
  static Future<void> init() async {
    _soundOn = await _readSoundOn();
    try {
      // 512 frames is about 12 ms of delay; the default 2048 is about 46 ms.
      await _engine.init(bufferSize: 512);
    } catch (e) {
      debugPrint('sfx: init failed, sound off: $e');
      return;
    }
    _click = await _load('click');
    _release = await _load('release');
    _tick = await _load('tick');
    _go = await _load('go');
    _win = await _load('win');
    _lose = await _load('lose');
    _lifecycle ??= AppLifecycleListener(onHide: _letSleep, onShow: _keepAwake);
    _keepAwake();
  }

  static Future<AudioSource?> _load(String name) async {
    try {
      return await _engine.loadAsset('assets/audio/$name.wav');
    } catch (e) {
      debugPrint('sfx: could not load $name: $e');
      return null;
    }
  }

  /// SoLoud shuts the audio output down after half a second of quiet, and
  /// restarting it would make the next tap late. A clip looping at zero volume
  /// keeps it running while the game is on screen.
  static void _keepAwake() {
    _letSleep();
    final clip = _click;
    if (!_soundOn || clip == null) return;
    try {
      final handle = _engine.play(clip, volume: 0, looping: true);
      _silence = handle;
      // Without this SoLoud ignores silent sounds and shuts down anyway.
      _engine.setInaudibleBehavior(handle, true, false);
    } catch (e) {
      debugPrint('sfx: could not keep audio awake: $e');
    }
  }

  static void _letSleep() {
    final handle = _silence;
    if (handle == null) return;
    _silence = null;
    _engine.stop(handle).catchError(_report);
  }

  /// Defaults to on, including when the read fails.
  static Future<bool> _readSoundOn() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_kSoundOn) ?? true;
    } catch (e) {
      debugPrint('sfx: could not read sound setting: $e');
      return true;
    }
  }

  /// Switches sound on or off and remembers it.
  static Future<void> setSoundOn(bool value) async {
    _soundOn = value;
    _keepAwake();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kSoundOn, value);
    } catch (e) {
      debugPrint('sfx: could not save sound setting: $e');
    }
  }

  /// Finger lands on a button.
  static void click() => _play(_click);

  /// Finger lifts off a button.
  static void release() => _play(_release);

  /// The colour wheel rolls past a colour.
  static void tick() => _play(_tick);

  /// Submitting a guess.
  static void go() => _play(_go);

  /// Code cracked.
  static void win() => _play(_win);

  /// Out of guesses.
  static void lose() => _play(_lose);

  /// The single gate for the sound setting: every clip routes through here.
  static void _play(AudioSource? clip) {
    if (!_soundOn || clip == null) return;
    try {
      _engine.play(clip);
    } catch (e) {
      _report(e);
    }
  }

  static void _report(Object e) => debugPrint('sfx: playback failed: $e');
}
