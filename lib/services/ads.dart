import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'no_ads.dart';
import 'sfx.dart';

/// Full-screen ads between levels, never during one. If anything here fails
/// (offline, consent refused, no ad to show) the game carries on without ads.
abstract final class Ads {
  /// An ad follows every third level: 3, 6, 9...
  static const _every = 3;

  /// Real ads only in store builds (`--dart-define=LIVE_ADS=true`); every other
  /// build gets Google's test ads. Tapping your own real ads can get the AdMob
  /// account suspended.
  static const _live = bool.fromEnvironment('LIVE_ADS');

  static final _unitId = switch ((_live, Platform.isIOS)) {
    (true, true) => 'ca-app-pub-6856346398926521/7270871227',
    (true, false) => 'ca-app-pub-6856346398926521/4030676394',
    (false, true) => 'ca-app-pub-3940256099942544/4411468910',
    (false, false) => 'ca-app-pub-3940256099942544/1033173712',
  };

  static InterstitialAd? _ad;
  static bool _started = false;

  /// Whether the law where the player lives requires a way to change their
  /// ad choices; settings shows a button when true.
  static bool privacyOptionsRequired = false;

  /// Asks for consent where it's needed, then loads the first ad. Call once,
  /// after the first frame.
  static void init() {
    if (NoAds.instance.owned) return;
    try {
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () => ConsentForm.loadAndShowConsentFormIfRequired((error) {
          if (error != null) debugPrint('ads: consent form: ${error.message}');
          _start();
        }),
        (error) {
          debugPrint('ads: consent check: ${error.message}');
          _start(); // consent given on an earlier launch still counts
        },
      );
    } catch (e) {
      debugPrint('ads: could not start: $e');
    }
  }

  static Future<void> _start() async {
    try {
      final consent = ConsentInformation.instance;
      privacyOptionsRequired =
          await consent.getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
      if (_started || !await consent.canRequestAds()) return;
      _started = true;
      await MobileAds.instance.initialize();
      await _load();
    } catch (e) {
      debugPrint('ads: could not start: $e');
    }
  }

  static Future<void> _load() => InterstitialAd.load(
    adUnitId: _unitId,
    request: const AdRequest(),
    adLoadCallback: InterstitialAdLoadCallback(
      onAdLoaded: (ad) => _ad = ad,
      onAdFailedToLoad: (error) =>
          debugPrint('ads: could not load: ${error.message}'),
    ),
  );

  static bool isDue(int clearedLevel) =>
      !NoAds.instance.owned && clearedLevel % _every == 0;

  /// Whether moving on from [clearedLevel] will show an ad. The win panel
  /// offers NO ADS only then.
  static bool isNext(int clearedLevel) => _ad != null && isDue(clearedLevel);

  /// Call when the player moves on from [clearedLevel]. Doesn't wait: the next
  /// level is already set up underneath, so a stuck ad can't block the game.
  static Future<void> afterLevel(int clearedLevel) async {
    if (!_started || NoAds.instance.owned) return;
    try {
      final ad = _ad;
      if (ad == null) return await _load(); // the last load failed; try again
      if (!isDue(clearedLevel)) return;
      _ad = null;
      void done(Ad ad) {
        ad.dispose();
        _load();
      }

      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: done,
        onAdFailedToShowFullScreenContent: (ad, error) {
          debugPrint('ads: could not show: ${error.message}');
          done(ad);
        },
      );
      await MobileAds.instance.setAppMuted(!Sfx.soundOn);
      await ad.show();
    } catch (e) {
      debugPrint('ads: could not show: $e');
    }
  }

  /// Lets the player change their ad consent.
  static void showPrivacyOptions() =>
      ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) debugPrint('ads: privacy form: ${error.message}');
      });
}
