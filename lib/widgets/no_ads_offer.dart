import 'package:flutter/material.dart';

import '../services/no_ads.dart';
import '../theme/app_theme.dart';
import 'pixel_button.dart';
import 'text_link.dart';

/// The NO ADS purchase. In settings it's a key with RESTORE PURCHASE under it;
/// with [link] it's one line of small text, for the win panel.
class NoAdsOffer extends StatelessWidget {
  const NoAdsOffer({super.key, this.link = false});

  final bool link;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: NoAds.instance,
    builder: (context, _) {
      final store = NoAds.instance;
      if (store.owned) {
        return Padding(
          padding: EdgeInsets.only(top: link ? 11 : 0, bottom: link ? 0 : 18),
          child: Text(
            'ADS REMOVED',
            style: AppText.label(10, color: context.shell.print),
          ),
        );
      }
      final price = store.price;
      final buy = price == null ? 'NO ADS' : 'NO ADS  $price';
      final onBuy = store.busy ? null : store.buy;
      final message = store.message;
      return Column(
        children: [
          if (link)
            TextLink(buy, onTap: onBuy)
          else ...[
            PixelButton(
              color: AppColors.button,
              width: 180,
              height: 36,
              smooth: true,
              label: buy,
              onTap: onBuy,
            ),
            const SizedBox(height: 4),
            TextLink(
              'RESTORE PURCHASE',
              onTap: store.busy ? null : store.restore,
            ),
          ],
          if (message != null)
            Padding(
              padding: EdgeInsets.only(bottom: link ? 0 : 10),
              child: Text(
                message,
                style: AppText.label(10, color: context.shell.text),
              ),
            ),
        ],
      );
    },
  );
}
