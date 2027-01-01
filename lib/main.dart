import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/menu_screen.dart';
import 'services/ads.dart';
import 'services/no_ads.dart';
import 'services/sfx.dart';
import 'services/theme_setting.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The OFL requires the licence to travel with the fonts; this puts it in
  // the app's licence page.
  LicenseRegistry.addLicense(() async* {
    for (final (font, file) in [
      ('PressStart2P', 'OFL-PressStart2P.txt'),
      ('VT323', 'OFL-VT323.txt'),
      ('Jersey 10', 'OFL-Jersey10.txt'),
      ('Space Grotesk', 'OFL-SpaceGrotesk.txt'),
    ]) {
      try {
        final text = await rootBundle.loadString('assets/fonts/$file');
        yield LicenseEntryWithLineBreaks([font], text);
      } catch (e) {
        debugPrint('Could not load licence $file: $e');
      }
    }
  });
  // Loads in the background; a sound played before it finishes is silent.
  Sfx.init();
  // The layout is designed for portrait only.
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Before the first frame, so a saved theme doesn't flash the other one.
  await ThemeSetting.load();
  await NoAds.instance.load();
  NoAds.instance.start();
  runApp(const DecoderApp());
  WidgetsBinding.instance.addPostFrameCallback((_) => Ads.init());
}

class DecoderApp extends StatelessWidget {
  const DecoderApp({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeData theme(ShellColors shell) => ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: shell.body,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.button,
        brightness: Brightness.dark,
      ),
      extensions: [shell],
    );
    return ValueListenableBuilder(
      valueListenable: ThemeSetting.mode,
      builder: (_, mode, _) => MaterialApp(
        title: 'Prismlock',
        debugShowCheckedModeBanner: false,
        theme: theme(ShellColors.cream),
        darkTheme: theme(ShellColors.midnight),
        themeMode: mode,
        home: const MenuScreen(),
      ),
    );
  }
}
