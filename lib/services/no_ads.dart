import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The one thing sold in the game: a one-time purchase that turns ads off for
/// good. No server; ownership is a saved flag, set when the store says so.
/// Adapted from Triset's store.
class NoAds extends ChangeNotifier {
  @visibleForTesting
  NoAds();

  static final instance = NoAds();

  /// Must match the product in App Store Connect and Play Console.
  static const productId = 'no_ads';
  static const _key = 'no_ads_owned';

  // A getter, not a field: touching it reaches the platform, which tests lack.
  InAppPurchase get _iap => InAppPurchase.instance;

  ProductDetails? _product;
  bool _busy = false;
  bool _owned = false;

  bool get owned => _owned;

  /// A purchase or restore is under way, so buttons must not start another.
  bool get busy => _busy;

  /// The store's price in the player's own currency; null until it loads.
  String? get price => _product?.price;

  /// What to tell the player about the last attempt, or null.
  String? message;

  /// Reads the saved flag. Await before the first frame, so a paying player
  /// never gets an ad or an ad-consent question.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _owned = prefs.getBool(_key) ?? false;
    } catch (e) {
      debugPrint('no ads: could not read the saved flag: $e');
    }
  }

  /// Starts listening to the store. Must run on every launch: a purchase cut
  /// short by a crash is delivered again here, and lost if nobody listens.
  void start() {
    try {
      _iap.purchaseStream.listen(
        onPurchases,
        onError: (Object e) => debugPrint('no ads: store stream: $e'),
      );
      if (!_owned) unawaited(_loadProduct());
    } catch (e) {
      debugPrint('no ads: could not reach the store: $e');
    }
  }

  Future<void> _loadProduct() async {
    try {
      if (!await _iap.isAvailable()) return;
      final found = await _iap.queryProductDetails({productId});
      if (found.productDetails.isEmpty) {
        debugPrint('no ads: no product: ${found.error?.message ?? productId}');
        return;
      }
      _product = found.productDetails.first;
      notifyListeners();
    } catch (e) {
      debugPrint('no ads: could not load the product: $e');
    }
  }

  Future<void> buy() => _attempt(() async {
    if (_product == null) await _loadProduct(); // offline at launch, say
    final product = _product;
    if (product == null) {
      message = 'STORE NOT AVAILABLE';
      return;
    }
    // Nothing is granted here: the answer arrives in [onPurchases].
    await _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
  });

  /// For a new phone or a reinstall. Apple requires a button for this.
  Future<void> restore() => _attempt(() async {
    await _iap.restorePurchases().timeout(const Duration(seconds: 30));
    // Says nothing itself about whether anything came back.
    if (!_owned) message = 'NO PURCHASE FOUND';
  });

  Future<void> _attempt(Future<void> Function() action) async {
    if (_busy || _owned) return;
    _busy = true;
    message = null;
    notifyListeners();
    try {
      await action();
    } catch (e) {
      debugPrint('no ads: $e');
      // Backing out of the payment sheet isn't an error worth showing.
      if (!'$e'.toLowerCase().contains('cancel')) {
        message = 'STORE NOT AVAILABLE';
      }
    }
    _busy = false;
    notifyListeners();
  }

  @visibleForTesting
  void onPurchases(List<PurchaseDetails> purchases) {
    for (final p in purchases) {
      switch (p.status) {
        case PurchaseStatus.purchased || PurchaseStatus.restored:
          if (p.productID == productId) _grant();
        case PurchaseStatus.pending:
          // Not paid yet, e.g. waiting for a parent; may take days. Must not
          // be completed below.
          message = 'WAITING FOR APPROVAL';
          continue;
        case PurchaseStatus.error:
          debugPrint('no ads: purchase failed: ${p.error?.message}');
          message = 'PURCHASE FAILED';
        case PurchaseStatus.canceled:
          message = null;
      }
      // Finish every purchase, failed ones too: otherwise the store sends it
      // again on each launch, and Google refunds it after three days.
      if (p.pendingCompletePurchase) {
        _iap
            .completePurchase(p)
            .catchError((Object e) => debugPrint('no ads: completing: $e'));
      }
    }
    notifyListeners();
  }

  void _grant() {
    message = null;
    if (_owned) return;
    _owned = true;
    unawaited(_save());
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, true);
    } catch (e) {
      debugPrint('no ads: could not save the flag: $e'); // restore fixes it
    }
  }
}
