import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// Runder Glas-Knopf für Kopfzeilen, mit Namen für VoiceOver.
class NavIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color? color;
  const NavIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      button: true,
      onTap: onPressed,
      excludeSemantics: true,
      child: GlassIconButton(
        size: 38,
        icon: Icon(icon,
            size: 19,
            color: color ?? CupertinoColors.label.resolveFrom(context)),
        onPressed: onPressed,
      ),
    );
  }
}
