import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/ads.dart';
import '../services/sfx.dart';
import '../services/theme_setting.dart';
import '../theme/app_theme.dart';
import 'no_ads_offer.dart';
import 'overlay_panel.dart';
import 'pixel_button.dart';
import 'text_link.dart';

/// Sound on/off and the light/dark theme. Changes apply and save at once.
class SettingsPanel extends StatefulWidget {
  const SettingsPanel({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  State<SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<SettingsPanel> {
  static final _privacyPolicy = Uri.parse(
    'https://galgim.github.io/prismlock/privacy-policy.html',
  );

  Future<void> _openPrivacyPolicy() async {
    try {
      await launchUrl(_privacyPolicy);
    } catch (e) {
      debugPrint('settings: could not open the privacy policy: $e');
    }
  }

  Widget _option(String label, bool selected, VoidCallback onTap) => Semantics(
    selected: selected,
    child: PixelButton(
      color: selected ? AppColors.button : context.shell.key,
      width: 60,
      height: 32,
      smooth: true,
      label: label,
      onTap: () {
        onTap(); // takes effect at once; only the saving is async
        setState(() {});
      },
      child: Text(
        label,
        style: AppText.display(
          18,
          color: selected ? AppColors.ink : context.shell.text,
        ),
      ),
    ),
  );

  Widget _setting(String title, List<Widget> options) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      children: [
        Text(title, style: AppText.label(10, color: context.shell.print)),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: options,
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final mode = ThemeSetting.mode.value;
    return OverlayPanel(
      title: 'SETTINGS',
      children: [
        _setting('SOUND', [
          _option('ON', Sfx.soundOn, () => Sfx.setSoundOn(true)),
          _option('OFF', !Sfx.soundOn, () => Sfx.setSoundOn(false)),
        ]),
        _setting('THEME', [
          for (final m in const [
            ThemeMode.light,
            ThemeMode.dark,
            ThemeMode.system,
          ])
            _option(m.name.toUpperCase(), mode == m, () => ThemeSetting.set(m)),
        ]),
        const NoAdsOffer(),
        if (Ads.privacyOptionsRequired)
          const Padding(
            padding: EdgeInsets.only(bottom: 14),
            child: PixelButton(
              color: AppColors.button,
              width: 180,
              height: 32,
              smooth: true,
              label: 'AD PRIVACY',
              onTap: Ads.showPrivacyOptions,
            ),
          ),
        PixelButton(
          color: AppColors.go,
          width: 180,
          height: 40,
          smooth: true,
          label: 'DONE',
          onTap: widget.onClose,
        ),
        const SizedBox(height: 4),
        TextLink('PRIVACY POLICY', onTap: _openPrivacyPolicy),
      ],
    );
  }
}
