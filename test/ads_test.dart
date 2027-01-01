import 'package:color_decoder/services/ads.dart';
import 'package:flutter_test/flutter_test.dart';

// Ads must stay rare, and the game must not break when ads never started
// (offline, consent refused).
void main() {
  test('an ad is due after every third level, not the first two', () {
    expect(
      [
        for (var l = 1; l <= 9; l++)
          if (Ads.isDue(l)) l,
      ],
      [3, 6, 9],
    );
  });

  test('moving on is safe when ads never started', () async {
    await Ads.afterLevel(3);
  });
}
