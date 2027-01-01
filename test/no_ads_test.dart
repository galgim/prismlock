import 'package:color_decoder/services/ads.dart';
import 'package:color_decoder/services/no_ads.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Guards money: only a paid or restored No Ads purchase turns ads off, and it
// stays that way after a restart.
PurchaseDetails _purchase(PurchaseStatus status, {String? id}) =>
    PurchaseDetails(
      productID: id ?? NoAds.productId,
      verificationData: PurchaseVerificationData(
        localVerificationData: '',
        serverVerificationData: '',
        source: '',
      ),
      transactionDate: null,
      status: status,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final status in [PurchaseStatus.purchased, PurchaseStatus.restored]) {
    test('${status.name} turns ads off, and it survives a restart', () async {
      final store = NoAds()..onPurchases([_purchase(status)]);
      expect(store.owned, isTrue);
      await pumpEventQueue();
      final restarted = NoAds();
      await restarted.load();
      expect(restarted.owned, isTrue);
    });
  }

  test('pending, failed, cancelled or another product grant nothing', () async {
    final store = NoAds()
      ..onPurchases([
        _purchase(PurchaseStatus.pending),
        _purchase(PurchaseStatus.error),
        _purchase(PurchaseStatus.canceled),
        _purchase(PurchaseStatus.purchased, id: 'something_else'),
      ]);
    expect(store.owned, isFalse);
    await pumpEventQueue();
    await store.load();
    expect(store.owned, isFalse);
  });

  test('a failed attempt after buying does not take it away', () {
    final store = NoAds()
      ..onPurchases([
        _purchase(PurchaseStatus.purchased),
        _purchase(PurchaseStatus.error),
      ]);
    expect(store.owned, isTrue);
  });

  test('owners get no ads', () async {
    expect(Ads.isDue(3), isTrue);
    SharedPreferences.setMockInitialValues({'no_ads_owned': true});
    await NoAds.instance.load();
    expect(Ads.isDue(3), isFalse);
  });
}
