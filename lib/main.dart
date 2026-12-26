import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'state/app_state.dart';
import 'pages/overview_page.dart';
import 'pages/board_page.dart';
import 'pages/settings_page.dart';
import 'pages/upcoming_page.dart';
import 'l10n/app_localizations.dart';
import 'navigation/nav_keys.dart';
import 'models/board.dart';
import 'models/column.dart' as deck;
import 'models/card_item.dart';
import 'theme/app_theme.dart';
import 'theme/design_tokens.dart';
import 'pages/card_detail_page.dart';
import 'services/background_poll_service.dart';
import 'widgets/tab_scope.dart';

import 'package:hive_flutter/hive_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('nextdeck_cache');
  // NC 2.0: Liquid-Glass-Shader vorwärmen, bevor die UI hochkommt —
  // verhindert Ruckler beim ersten Glass-Rendering.
  await LiquidGlassWidgets.initialize();
  runApp(LiquidGlassWidgets.wrap(child: const NextDeckApp()));
  // iOS Background Fetch wird ERST NACH dem ersten Frame initialisiert,
  // damit ein langsamer BGTaskScheduler-Init die UI nicht blockiert.
  // Plus Try-Catch, falls das Plugin auf neueren iOS-Versionen
  // unerwartet wirft.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    Future.delayed(const Duration(seconds: 2), () async {
      try {
        await initializeBackgroundFetch();
      } catch (e, st) {
        debugPrint('[main] initializeBackgroundFetch failed: $e\n$st');
      }
    });
  });
}

class NextDeckApp extends StatelessWidget {
  const NextDeckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState()..init(),
      // Nur bei Hell/Dunkel, Board-Farbe oder Anmelde-Zustand neu bauen,
      // nicht bei jeder Kartenänderung.
      child: Builder(
        builder: (context) {
          final app = context.read<AppState>();
          final platformBrightness = MediaQuery.platformBrightnessOf(context);
          app.updatePlatformBrightness(platformBrightness);
          final isDark = context.select<AppState, bool>((a) => a.isDarkMode);
          final theme = CupertinoThemeData(
            brightness: isDark ? Brightness.dark : Brightness.light,
          );
          // NC 2.0 „farbstark": der Glass-Glow folgt der aktiven Board-Farbe.
          // Dadurch färbt sich das UI-Chrome (Tab-Bar-Indikator, Buttons)
          // dezent nach dem Board, in dem der User gerade arbeitet.
          final Color accent =
              AppTheme.boardColorFrom(context.select<AppState, String?>(
                      (a) => a.activeBoard?.color)) ??
                  const Color(0xFF1E88E5);
          final glassTheme = GlassThemeData(
            brightness: isDark ? Brightness.dark : Brightness.light,
            light: GlassThemeVariant.light.copyWith(
              glowColors: GlassGlowColors(
                primary: accent,
                glowBlurRadius: 24,
                glowOpacity: 0.55,
              ),
              borderRadius: DT.radiusXl,
            ),
            dark: GlassThemeVariant.dark.copyWith(
              glowColors: GlassGlowColors(
                primary: accent,
                glowBlurRadius: 24,
                glowOpacity: 0.6,
              ),
              borderRadius: DT.radiusXl,
            ),
          );
          return CupertinoApp(
            debugShowCheckedModeBanner: false,
            theme: theme,
            localeResolutionCallback: (deviceLocale, supported) {
              // Sprache kommt von iOS (auch pro App einstellbar)
              final code = deviceLocale?.languageCode;
              final language = code == 'de' || code == 'es' ? code! : 'en';
              Intl.defaultLocale = language;
              return Locale(language);
            },
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              L10n.delegate,
            ],
            supportedLocales: const [
              Locale('de'),
              Locale('en'),
              Locale('es'),
            ],
            home: GlassTheme(data: glassTheme, child: const _RootTabs()),
          );
        },
      ),
    );
  }
}

class _RootTabs extends StatefulWidget {
  const _RootTabs();

  @override
  State<_RootTabs> createState() => _RootTabsState();
}

class _RootTabsState extends State<_RootTabs> {
  AppState? _appRef;
  bool _openingFromWidget = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = context.read<AppState>();
    if (_appRef == null) {
      _appRef = app;
      app.addListener(_handleAppChange);
    }
  }

  @override
  void dispose() {
    _appRef?.removeListener(_handleAppChange);
    super.dispose();
  }

  void _handleAppChange() {
    if (!mounted || _openingFromWidget) return;
    final app = _appRef;
    if (app == null) return;
    final pending = app.pendingOpenCard;
    if (pending == null) return;
    _openingFromWidget = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await _openPendingCard(app, pending);
      } catch (e) {
        debugPrint('[main] open card failed: $e');
      } finally {
        _openingFromWidget = false;
      }
    });
  }

  Future<void> _openPendingCard(AppState app, PendingCardOpen pending) async {
    if (!mounted) return;
    final boardIdx = app.boards.indexWhere((b) => b.id == pending.boardId);
    if (boardIdx < 0) return; // Boards noch nicht geladen → nächster Versuch
    final board = app.boards[boardIdx];
    await app.setActiveBoard(board);
    if (app.columnsForBoard(board.id).isEmpty) {
      await app.refreshColumnsFor(board, forceNetwork: true);
    }
    final columns = app.columnsForBoard(board.id);
    if (columns.isEmpty) return;
    final stack = _resolveStackForCard(columns, pending);
    if (stack == null) return;
    // Karte nur für die Farbe nötig. Fehlt sie lokal, lädt die Detailseite
    // sie über ihre ID — nie ersatzweise eine andere öffnen.
    final cardIdx = stack.cards.indexWhere((c) => c.id == pending.cardId);
    final bg = AppTheme.cardBg(
        app,
        cardIdx < 0 ? const [] : stack.cards[cardIdx].labels,
        columns.indexOf(stack).clamp(0, columns.length),
        cardIdx < 0 ? 0 : cardIdx);
    app.consumePendingOpenCardAny();
    app.selectTab(1);
    final nav = AppNavKeys.boardNavKey.currentState;
    nav?.popUntil((route) => route.isFirst);
    // Nicht auf das Schließen warten: Sonst blieben weitere Aufrufe aus dem
    // Widget wirkungslos, solange die Karte offen ist.
    unawaited(nav?.push(
          CupertinoPageRoute(
            builder: (_) => CardDetailPage(
              cardId: pending.cardId,
              boardId: board.id,
              stackId: stack.id,
              bgColor: bg,
              startEditing: pending.edit,
            ),
          ),
        ) ??
        Future<void>.value());
  }

  deck.Column? _resolveStackForCard(
      List<deck.Column> columns, PendingCardOpen pending) {
    // Die Liste aus dem Link kann veraltet sein: Wo die Karte jetzt liegt,
    // geht vor.
    for (final col in columns) {
      if (col.cards.any((c) => c.id == pending.cardId)) return col;
    }
    for (final col in columns) {
      if (col.id == pending.stackId) return col;
    }
    return columns.isNotEmpty ? columns.first : null;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppState>();
    final boardColor = AppTheme.boardColorFrom(
        context.select<AppState, String?>((a) => a.activeBoard?.color));
    final authFailed = context.select<AppState, bool>((a) => a.authFailed);
    final coolingDown =
        context.select<AppState, bool>((a) => a.serverCoolingDown);
    final l10n = L10n.of(context);
    final mqBottom = MediaQuery.of(context).padding.bottom;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    // Wir hören direkt auf den `CupertinoTabController` (ChangeNotifier).
    // Wichtig: `app.selectTab(index)` setzt nur `tabController.index = …`
    // und ruft KEIN notifyListeners auf AppState. Ohne AnimatedBuilder
    // würde der Tab-Wechsel unsichtbar bleiben.
    return AnimatedBuilder(
      animation: app.tabController,
      builder: (context, _) {
        final currentIndex = app.tabController.index;

        // Unsichtbare Tabs: keine Neuaufbauten, keine laufenden Animationen
        Widget tab(int index, GlobalKey<NavigatorState> key, Widget page) =>
            TickerMode(
              enabled: index == currentIndex,
              child: TabScope(
                index: index,
                child: CupertinoTabView(
                    navigatorKey: key, builder: (_) => page),
              ),
            );

        void handleTap(int index) {
          if (index == currentIndex) {
            final nav = (index == 0)
                ? AppNavKeys.upcomingNavKey
                : (index == 1)
                    ? AppNavKeys.boardNavKey
                    : (index == 2)
                        ? AppNavKeys.overviewNavKey
                        : AppNavKeys.settingsNavKey;
            nav.currentState?.popUntil((r) => r.isFirst);
          }
          app.selectTab(index);
        }

        return CupertinoPageScaffold(
          child: Stack(
            children: [
              // 1) Tab-Inhalte: IndexedStack hält den State aller Tabs.
              Positioned.fill(
                child: IndexedStack(
                  index: currentIndex,
                  children: [
                    tab(0, AppNavKeys.upcomingNavKey, const UpcomingPage()),
                    tab(1, AppNavKeys.boardNavKey, const BoardPage()),
                    tab(2, AppNavKeys.overviewNavKey, const OverviewPage()),
                    tab(3, AppNavKeys.settingsNavKey, const SettingsPage()),
                  ],
                ),
              ),

              // 2) NC 2.0: Liquid-Glass-Tab-Bar mit echter Refraktion.
              // Icons neu gedacht: Kalender (Anstehend), Kanban-Spalten
              // (Board), App-Grid (Übersicht), Regler (Einstellungen).
              // Der Indikator glüht in der aktiven Board-Farbe.
              // Anmeldung abgelehnt oder Server drosselt: überall zeigen,
              // nicht nur in „Anstehend".
              if ((authFailed || coolingDown) &&
                  currentIndex != 3 &&
                  !keyboardOpen)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: DT.tabBarReserve,
                  child: GestureDetector(
                    onTap: authFailed ? () => app.selectTab(3) : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color:
                            authFailed ? AppTheme.dueOverdue : AppTheme.dueSoon,
                        borderRadius: BorderRadius.circular(DT.radiusL),
                        boxShadow: DT.shadowM(app.isDarkMode),
                      ),
                      child: Text(
                        authFailed
                            ? l10n.authFailedBanner
                            : l10n.serverCooldownBanner,
                        style: const TextStyle(
                            color: CupertinoColors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            height: 1.3),
                      ),
                    ),
                  ),
                ),

              // Beim Tippen ausblenden: Sonst schiebt die Tastatur die Leiste
              // über das Eingabefeld.
              if (!keyboardOpen)
                Positioned(
                left: 0,
                right: 0,
                bottom: mqBottom > 0 ? 0 : DT.spaceS,
                // Wie bei iOS wächst die Leiste nicht mit der Schriftgröße mit,
                // sonst laufen die Beschriftungen ineinander.
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.15,
                  child: GlassTabBar.bottom(
                  selectedIndex: currentIndex,
                  onTabSelected: handleTap,
                  indicatorColor:
                      boardColor?.withOpacity(0.35),
                  tabs: [
                    GlassTab(
                      icon: const Icon(CupertinoIcons.calendar),
                      activeIcon:
                          const Icon(CupertinoIcons.calendar_badge_plus),
                      label: l10n.navUpcoming,
                    ),
                    GlassTab(
                      icon: const Icon(CupertinoIcons.rectangle_split_3x1),
                      activeIcon: const Icon(
                          CupertinoIcons.rectangle_split_3x1_fill),
                      label: l10n.navBoard,
                      glowColor: boardColor,
                    ),
                    GlassTab(
                      icon: const Icon(CupertinoIcons.square_grid_2x2),
                      activeIcon:
                          const Icon(CupertinoIcons.square_grid_2x2_fill),
                      label: l10n.overview,
                    ),
                    GlassTab(
                      icon: const Icon(CupertinoIcons.slider_horizontal_3),
                      label: l10n.settingsTitle,
                    ),
                  ],
                ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
