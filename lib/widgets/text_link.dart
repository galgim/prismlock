import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'pixel_button.dart';

/// Small underlined text that acts as a button. Null [onTap] disables it.
class TextLink extends StatelessWidget {
  const TextLink(this.text, {super.key, required this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final label = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Text(
        text,
        style: AppText.label(
          10,
          color: context.shell.print,
        ).copyWith(decoration: TextDecoration.underline),
      ),
    );
    if (onTap == null) return label;
    return Semantics(
      button: true,
      child: PressSounds(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: label,
        ),
      ),
    );
  }
}
