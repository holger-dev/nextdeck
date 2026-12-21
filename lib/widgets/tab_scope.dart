import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';

/// Reicht den [AppState] an einen Tab weiter, meldet Änderungen aber nur,
/// solange dieser Tab sichtbar ist.
///
/// Alle vier Tabs bleiben im Hintergrund aufgebaut. Ohne diese Schranke
/// baute jede Änderung alle vier neu auf, samt geöffneter Unterseiten.
/// Verpasste Änderungen holt der Tab beim Wechsel nach.
class TabScope extends StatelessWidget {
  final int index;
  final Widget child;
  const TabScope({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    final app = Provider.of<AppState>(context, listen: false);
    return InheritedProvider<AppState>.value(
      value: app,
      startListening: (element, app) {
        var stale = false;
        bool visible() => app.tabController.index == index;
        void onAppChange() {
          if (visible()) {
            element.markNeedsNotifyDependents();
          } else {
            stale = true;
          }
        }

        void onTabChange() {
          if (!stale || !visible()) return;
          stale = false;
          element.markNeedsNotifyDependents();
        }

        app.addListener(onAppChange);
        app.tabController.addListener(onTabChange);
        return () {
          app.removeListener(onAppChange);
          app.tabController.removeListener(onTabChange);
        };
      },
      child: child,
    );
  }
}
