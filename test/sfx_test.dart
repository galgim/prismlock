import 'package:color_decoder/services/sfx.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Every widget test taps buttons without loading the native audio engine.
  test('playing before init is a silent no-op', () {
    expect(Sfx.click, returnsNormally);
    expect(Sfx.win, returnsNormally);
  });
}
