import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:nextdeck/l10n/app_localizations.dart';
import 'package:nextdeck/main.dart';
import 'package:nextdeck/navigation/nav_keys.dart';
import 'package:nextdeck/pages/board_search_page.dart';
import 'package:nextdeck/pages/card_detail_page.dart';
import 'package:nextdeck/pages/debug_log_page.dart';
import 'package:nextdeck/pages/global_search_page.dart';
import 'package:nextdeck/pages/stack_reorder_page.dart';
import 'package:nextdeck/state/app_state.dart';
import 'package:provider/provider.dart';

import 'support/testserver.dart';

/// Baut alle Ansichten in verschiedenen Größen, Sprachen und Schriftgrößen
/// auf und schlägt fehl, sobald etwas nicht hineinpasst.
/// Mit NEXTDECK_SHOTS=<Ordner> entstehen dazu Bilder.

class Look {
  const Look(this.name, this.size, this.lang,
      {this.dark = false, this.scale = 1});
  final String name, lang;
  final Size size;
  final bool dark;
  final double scale;
}

const looks = [
  Look('iphone_se', Size(320, 568), 'de'),
  Look('iphone_pro_dunkel', Size(402, 874), 'en', dark: true),
  Look('iphone_max', Size(440, 956), 'es'),
  Look('iphone_grosse_schrift', Size(402, 874), 'de', scale: 2),
  Look('iphone_se_riesige_schrift', Size(320, 568), 'de', scale: 3.1),
  Look('ipad_hoch', Size(820, 1180), 'de'),
  Look('ipad_quer_dunkel', Size(1180, 820), 'es', dark: true),
  Look('ipad_grosse_schrift', Size(1180, 820), 'de', scale: 2),
];

Map<String, dynamic> _card(int id, String title,
        {String description = '',
        Duration? due,
        bool done = false,
        List<Map<String, dynamic>> labels = const [],
        List<String> people = const []}) =>
    {
      'id': id,
      'title': title,
      'description': description,
      'duedate':
          due == null ? null : DateTime.now().add(due).millisecondsSinceEpoch,
      'done': done ? DateTime.now().millisecondsSinceEpoch : null,
      'order': id,
      'labels': labels,
      'assignedUsers': [
        for (final p in people) {'id': p, 'displayName': p}
      ],
    };

Future<void> _fillCache() async {
  final box = Hive.box('nextdeck_cache');
  const red = {'id': 1, 'title': 'Handlung erforderlich', 'color': 'D81B60'};
  const blue = {'id': 2, 'title': 'Zu überprüfen', 'color': '1E88E5'};
  await box.putAll({
    'cache_migration_v2': true,
    'activeBoardId': 1,
    'boards': [
      {
        'id': 1, 'title': 'Vereinsfest Organisation und Helferplanung', //
        'color': '43A047', 'archived': false
      },
      {'id': 2, 'title': 'Haus', 'color': 'F4511E', 'archived': false},
      {'id': 3, 'title': 'Altes Board', 'color': '8E24AA', 'archived': true},
    ],
    'columns_1': [
      {
        'id': 11, 'title': 'Offen und noch nicht zugeteilt', 'order': 0, //
        'cards': [
          _card(101,
              'Donaudampfschifffahrtsgesellschaft wegen Genehmigung anrufen',
              description: '## Ablauf\n\n- [x] Nummer suchen\n- [ ] Anrufen\n\n'
                  'Mehr auf https://example.org/eine/sehr/lange/adresse/ohne/umbruch',
              due: const Duration(days: -3),
              labels: [red, blue],
              people: ['Maximiliane Oberhuber-Schmidt', 'ben', 'cem']),
          _card(102, 'Zelt', due: const Duration(hours: 3), labels: [blue]),
          _card(103, 'Ohne alles'),
        ],
      },
      {
        'id': 12, 'title': 'In Arbeit', 'order': 1, //
        'cards': [_card(104, 'Plakate', due: const Duration(days: 5))],
      },
      {
        'id': 13, 'title': 'Erledigt', 'order': 2, //
        'cards': [_card(105, 'Termin', done: true)],
      },
    ],
    'columns_2': [
      {
        'id': 21, 'title': 'To Do', 'order': 0, //
        'cards': [_card(201, 'Heizung', due: const Duration(days: 30))],
      },
    ],
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  for (final look in looks) {
    testWidgets('Darstellung ${look.name}', (t) async {
      await t.runAsync(() async {
        await resetApp();
        HttpOverrides.global = _NoNetwork();
        await _fillCache();
      });
      FlutterSecureStorage.setMockInitialValues({
        'themeMode': look.dark ? 'dark' : 'light',
        'baseUrl': 'https://cloud.example.org',
        'username': 'maximiliane.oberhuber@example.org',
        'password': 'x',
        'activeBoardId': '1',
      });
      final phone = look.size.shortestSide < 600;
      t.view
        ..devicePixelRatio = 1
        ..physicalSize = look.size
        ..padding = FakeViewPadding(
            top: look.size.height < 600 ? 20 : (phone ? 59 : 24),
            bottom: look.size.height < 600 ? 0 : (phone ? 34 : 20));
      t.platformDispatcher
        ..localesTestValue = [Locale(look.lang)]
        ..textScaleFactorTestValue = look.scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearAllTestValues);

      // Layoutfehler sammeln, damit ein Lauf alle Stellen zeigt
      final problems = <String>{};
      var page = 'start';
      final previous = FlutterError.onError;
      FlutterError.onError = (d) {
        final where =
            RegExp(r'lib/[\w/]+\.dart:\d+').firstMatch(d.toString())?.group(0);
        problems
            .add('$page: ${d.exceptionAsString().split('\n').first} ($where)');
      };

      late AppState app;
      try {
        await t.pumpWidget(RepaintBoundary(
            key: const ValueKey('shot'),
            child: LiquidGlassWidgets.wrap(child: const NextDeckApp())));
        app = t.element(find.byType(CupertinoApp)).read<AppState>();
        for (var i = 0; i < 20; i++) {
          await t.pump(const Duration(milliseconds: 500));
        }

        Future<void> look_(String name) async {
          await t.pump(const Duration(milliseconds: 600));
          await t.pump(const Duration(milliseconds: 600));
          final dir = Platform.environment['NEXTDECK_SHOTS'];
          if (dir == null) return;
          final b = t.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('shot')));
          await t.runAsync(() async {
            final img = await b.toImage();
            final png = await img.toByteData(format: ui.ImageByteFormat.png);
            await File('$dir/${look.name}_$name.png')
                .writeAsBytes(png!.buffer.asUint8List());
          });
        }

        Future<void> open(String name, Widget child) async {
          page = name;
          final nav = AppNavKeys.boardNavKey.currentState!;
          nav.push(CupertinoPageRoute<void>(builder: (_) => child));
          await look_(name);
          nav.popUntil((r) => r.isFirst);
          await t.pump(const Duration(seconds: 1));
        }

        const tabs = ['anstehend', 'board', 'uebersicht', 'einstellungen'];
        for (final i in [0, 2, 3, 1]) {
          page = tabs[i];
          app.selectTab(i);
          await look_(page);
          if (i == 3) {
            // Alle Bereiche aufklappen, von unten nach oben
            final l10n = L10n(Locale(look.lang));
            for (final title in [
              l10n.helpAndInfo,
              l10n.syncSection,
              l10n.appearance,
            ]) {
              final area = find
                  .descendant(
                      of: find.byKey(AppNavKeys.settingsNavKey),
                      matching: find.byType(Scrollable))
                  .first;
              t.state<ScrollableState>(area).position.jumpTo(0);
              await t.pump(const Duration(seconds: 1));
              await t.scrollUntilVisible(find.text(title), 80,
                  scrollable: area);
              await t.pump(const Duration(seconds: 1));
              // Direkt auslösen: Der Titel kann unter der Tab-Leiste liegen
              t
                  .widget<GestureDetector>(find
                      .ancestor(
                          of: find.text(title),
                          matching: find.byType(GestureDetector))
                      .first)
                  .onTap!();
              await t.pump(const Duration(seconds: 1));
            }
            final list = find.descendant(
                of: find.byKey(AppNavKeys.settingsNavKey),
                matching: find.byType(Scrollable));
            for (var n = 0; n < 8 && list.evaluate().isNotEmpty; n++) {
              await t.drag(list.first, Offset(0, -look.size.height * .6),
                  warnIfMissed: false);
              await look_('${page}_$n');
            }
          }
        }
        await open('karte',
            const CardDetailPage(cardId: 101, boardId: 1, stackId: 11));
        await open('board_suche', const BoardSearchPage());
        await open('suche', const GlobalSearchPage());
        await open('listen_sortieren',
            const StackReorderPage(boardId: 1, boardTitle: 'Vereinsfest'));
        await open('protokoll', const DebugLogPage());

        if (phone) {
          page = 'neue_karte';
          await app.handleDeepLink(Uri.parse('nextdeck://quick-add?board=1'));
          t.view.viewInsets = const FakeViewPadding(bottom: 260);
          for (var i = 0; i < 4; i++) {
            await t.pump(const Duration(milliseconds: 300));
          }
          expect(find.text(L10n(Locale(look.lang)).addDescription),
              findsWidgets);
          await look_(page);
        }
      } finally {
        FlutterError.onError = previous;
        await t.runAsync(app.signOut);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(minutes: 2));
      }
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }
}

class _NoNetwork extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw const SocketException('kein Netz im Test');
}
