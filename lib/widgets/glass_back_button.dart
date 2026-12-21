import 'package:flutter/cupertino.dart';

import 'nav_icon_button.dart';

/// NC 2.0: Zurück-Button im Glass-Look für gepushte Seiten — ersetzt den
/// iOS-Standard-Back (blaues Chevron + „Zurück"-Text), damit die Navigation
/// überall den 38-px-GlassIconButton-Stil der App nutzt. Die Edge-Swipe-
/// Geste zum Zurückgehen bleibt davon unberührt.
class GlassBackButton extends StatelessWidget {
  final Color? color;
  const GlassBackButton({super.key, this.color});

  @override
  Widget build(BuildContext context) {
    return NavIconButton(
      icon: CupertinoIcons.chevron_left,
      label: CupertinoLocalizations.of(context).backButtonLabel,
      color: color,
      onPressed: () => Navigator.of(context).maybePop(),
    );
  }
}
