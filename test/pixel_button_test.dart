import 'package:color_decoder/widgets/pixel_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The haptic fires in the same callback as the key-down sound, and unlike
  // the sound it can be observed in a test.
  testWidgets(
    'feedback on touch, action on letting go, even in a scroll view',
    (tester) async {
      var haptics = 0, taps = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') haptics++;
          return null;
        },
      );
      Widget app(VoidCallback? onTap) => MaterialApp(
        home: SingleChildScrollView(
          child: PixelButton(
            color: Colors.red,
            width: 80,
            height: 80,
            label: 'GO',
            onTap: onTap,
          ),
        ),
      );

      await tester.pumpWidget(app(() => taps++));
      final finger = await tester.startGesture(
        tester.getCenter(find.byType(PixelButton)),
      );
      expect((haptics, taps), (1, 0));
      await finger.up();
      expect((haptics, taps), (1, 1));

      await tester.pumpWidget(app(null));
      await tester.tap(find.byType(PixelButton));
      expect((haptics, taps), (1, 1), reason: 'disabled button stays quiet');
    },
  );
}
