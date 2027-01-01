import 'package:color_decoder/widgets/control_deck.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The wheel ticks only while rolling, judged by isScrollingNotifier. This
  // pins down that a swipe counts as rolling and a jump in code does not.
  testWidgets('a swipe rolls the wheel, a slot change jumps it', (
    tester,
  ) async {
    final wheel = FixedExtentScrollController();
    addTearDown(wheel.dispose);
    final rolling = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: ColorWheel(
            controller: wheel,
            colorCount: 6,
            onChanged: (_) =>
                rolling.add(wheel.position.isScrollingNotifier.value),
            onStep: null,
          ),
        ),
      ),
    );

    wheel.jumpToItem(2);
    await tester.pumpAndSettle();
    expect(rolling, isNotEmpty);
    expect(rolling, everyElement(isFalse));

    rolling.clear();
    await tester.fling(
      find.byType(ListWheelScrollView),
      const Offset(0, -80),
      800,
    );
    await tester.pumpAndSettle();
    expect(rolling, isNotEmpty);
    expect(rolling, everyElement(isTrue));
  });
}
