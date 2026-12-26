import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:nextdeck/main.dart';
import 'package:nextdeck/pages/card_detail_page.dart';
import 'package:nextdeck/services/nextcloud_deck_api.dart';
import 'package:nextdeck/state/app_state.dart';
import 'package:provider/provider.dart';

import 'support/testserver.dart';

/// Bedient die echte App gegen eine Test-Nextcloud mit Deck.
/// Start: siehe test/README.md. Legt ein eigenes Board an und löscht es wieder.
void main() {
  final binding = LiveTestWidgetsFlutterBinding.ensureInitialized();
  // Bilder nur auf Anforderung: Ohne Grafikkarte kostet jedes rund 0,2 s.
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;
  if (LiveConfig.skip != null) {
    test('Test-Nextcloud', () {}, skip: LiveConfig.skip);
    return;
  }

  late TestServer server;
  late int boardId, stackA, stackB;
  final auth =
      'Basic ${base64Encode(utf8.encode('${LiveConfig.user}:${LiveConfig.password}'))}';

  Future<dynamic> api(String method, String path, [Object? body]) async {
    final client = HttpClient();
    try {
      final req = await client.openUrl(
          method,
          Uri.parse(LiveConfig.url!)
              .resolve('/index.php/apps/deck/api/v1.0$path'));
      req.headers
        ..set('authorization', auth)
        ..set('OCS-APIRequest', 'true')
        ..contentType = ContentType.json;
      if (body != null) req.add(utf8.encode(jsonEncode(body)));
      final res = await req.close();
      final text = await utf8.decodeStream(res);
      if (res.statusCode >= 300) {
        throw StateError('$method $path: ${res.statusCode} $text');
      }
      return text.isEmpty ? null : jsonDecode(text);
    } finally {
      client.close();
    }
  }

  Future<List<Map<String, dynamic>>> cards(int stack) async =>
      (((await api('GET', '/boards/$boardId/stacks/$stack'))['cards'] ?? [])
              as List)
          .cast<Map<String, dynamic>>();
  Future<Map<String, dynamic>> card(int stack, String title) async =>
      (await cards(stack)).singleWhere((c) => c['title'] == title);
  Future<int> newCard(int stack, String title,
          {String description = ''}) async =>
      (await api('POST', '/boards/$boardId/stacks/$stack/cards',
          {'title': title, 'description': description}))['id'] as int;

  setUpAll(() async {
    await resetApp();
    await loadFonts();
    server = await TestServer.start(upstream: Uri.parse(LiveConfig.url!));
    boardId = (await api(
        'POST', '/boards', {'title': 'Autotest', 'color': '43A047'}))['id'];
    stackA = (await api('POST', '/boards/$boardId/stacks',
        {'title': 'Offen', 'order': 0}))['id'];
    stackB = (await api('POST', '/boards/$boardId/stacks',
        {'title': 'In Arbeit', 'order': 1}))['id'];
  });

  tearDownAll(() async {
    await api('DELETE', '/boards/$boardId');
    await server.stop();
  });

  setUp(() async {
    server.net = Net.ok;
    server.log.clear();
    await resetApp();
    FlutterSecureStorage.setMockInitialValues({
      'baseUrl': server.url,
      'username': LiveConfig.user,
      'password': LiveConfig.password,
      'defaultBoardId': '$boardId',
      'activeBoardId': '$boardId',
    });
  });

  Future<void> shot(WidgetTester t, String name) async {
    final dir = Platform.environment['NEXTDECK_SHOTS'];
    if (dir == null) return;
    final boundary = t.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('shot')));
    final img = await boundary.toImage(pixelRatio: 1);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    await File('$dir/$name.png').writeAsBytes(png!.buffer.asUint8List());
  }

  Future<void> until(WidgetTester t, bool Function() done, String what,
      {int seconds = 15}) async {
    final end = DateTime.now().add(Duration(seconds: seconds));
    while (!done()) {
      if (DateTime.now().isAfter(end)) {
        await shot(t, 'zeit_abgelaufen');
        fail('Zeit abgelaufen: $what');
      }
      await t.pump(const Duration(milliseconds: 150));
    }
    await t.pump(const Duration(milliseconds: 400));
  }

  Future<AppState> openApp(WidgetTester t) async {
    await binding.setSurfaceSize(const Size(402, 874));
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(402, 874);
    addTearDown(t.view.reset);
    t.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(() => binding.setSurfaceSize(null));
    addTearDown(t.platformDispatcher.clearLocalesTestValue);
    await t.pumpWidget(RepaintBoundary(
        key: const ValueKey('shot'),
        child: LiquidGlassWidgets.wrap(child: const NextDeckApp())));
    final app = t.element(find.byType(CupertinoApp)).read<AppState>();
    // Auch nach einem Fehlschlag schließen, sonst läuft die App weiter.
    addTearDown(() async {
      server.net = Net.ok;
      await app.signOut();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
    await until(
        t,
        () => app.columnsForBoard(boardId).length == 2 && !app.bootSyncing,
        'erster Abgleich');
    await app.setActiveBoard(app.boards.firstWhere((b) => b.id == boardId));
    await t.pump(const Duration(seconds: 1));
    return app;
  }

  Future<void> openCard(WidgetTester t, int stack, int id) async {
    final ctx = t.element(find.byType(CupertinoTabView).first);
    Navigator.of(ctx, rootNavigator: true).push(CupertinoPageRoute(
        builder: (_) =>
            CardDetailPage(cardId: id, boardId: boardId, stackId: stack)));
    await until(
        t, () => find.byType(CardDetailPage).evaluate().isNotEmpty, 'Karte');
    await t.pump(const Duration(seconds: 1));
  }

  Finder field(String placeholder) => find.byWidgetPredicate(
      (w) => w is CupertinoTextField && w.placeholder == placeholder);

  Future<void> fillSheet(WidgetTester t, String title,
      [String? description]) async {
    await t.tap(find.byIcon(CupertinoIcons.add).last);
    await until(t, () => field('Titel').evaluate().isNotEmpty, 'Blatt');
    await t.enterText(field('Titel'), title);
    if (description != null) {
      await t.enterText(field('Beschreibung hinzufügen').last, description);
    }
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(find.text('Hinzufügen'));
  }

  testWidgets('Karte über das Blatt anlegen, mit und ohne Beschreibung',
      (t) async {
    await openApp(t);
    await shot(t, 'board');
    await fillSheet(t, 'Nur Titel');
    await until(t, () => find.text('Neue Karte').evaluate().isEmpty, 'zu');
    await fillSheet(t, 'Mit Text', 'Zeile 1\n- [ ] Aufgabe');
    await until(t, () => find.text('Neue Karte').evaluate().isEmpty, 'zu');
    expect((await card(stackA, 'Nur Titel'))['description'], anyOf('', null));
    expect((await card(stackA, 'Mit Text'))['description'],
        'Zeile 1\n- [ ] Aufgabe');
    expect(find.text('Nur Titel'), findsOneWidget);
    await shot(t, 'board_mit_karten');
  });

  testWidgets('Anlegen ohne Netz behält den Text', (t) async {
    await openApp(t);
    server.net = Net.offline;
    await fillSheet(t, 'Ohne Netz');
    await until(
        t,
        () =>
            find.textContaining('Dein Text ist noch da').evaluate().isNotEmpty,
        'Fehlerhinweis');
    await shot(t, 'neue_karte_fehler');
    expect(find.text('Ohne Netz'), findsOneWidget);
    server.net = Net.ok;
    await t.tap(find.text('Hinzufügen'));
    await until(t, () => find.text('Neue Karte').evaluate().isEmpty, 'zu');
    await card(stackA, 'Ohne Netz'); // genau eine
  });

  testWidgets('Person zuweisen und entfernen', (t) async {
    final id = await newCard(stackA, 'Zuweisen');
    await openApp(t);
    await openCard(t, stackA, id);
    await t.tap(find.text('Zugewiesen'));
    final person = find.descendant(
        of: find.byType(CupertinoActionSheet),
        matching: find.textContaining(LiveConfig.user));
    await until(t, () => person.evaluate().isNotEmpty, 'Personenliste');
    await shot(t, 'zuweisen');
    await t.tap(person.first);
    await t.pump(const Duration(seconds: 2));
    var c = await card(stackA, 'Zuweisen');
    expect((c['assignedUsers'] as List).single['participant']['uid'],
        LiveConfig.user);
    await shot(t, 'karte_zugewiesen');
    final remove = find.byIcon(CupertinoIcons.xmark);
    await t.tap(remove.evaluate().isNotEmpty
        ? remove.last
        : find.byIcon(CupertinoIcons.clear_circled_solid).last);
    await t.pump(const Duration(seconds: 2));
    c = await card(stackA, 'Zuweisen');
    expect(c['assignedUsers'], isEmpty);
  });

  testWidgets('Speichern ohne Netz: Hinweis, danach erneut senden', (t) async {
    final id = await newCard(stackA, 'Offline', description: 'alt');
    await openApp(t);
    await openCard(t, stackA, id);
    server.net = Net.offline;
    await t.enterText(find.widgetWithText(CupertinoTextField, 'Offline').last,
        'Offline geändert');
    await until(t, () => find.text('Nicht gespeichert').evaluate().isNotEmpty,
        'Hinweis');
    await shot(t, 'nicht_gespeichert');
    server.net = Net.ok;
    await t.tap(find.text('Erneut'));
    await until(t, () => find.text('Nicht gespeichert').evaluate().isEmpty,
        'gespeichert');
    await t.pump(const Duration(seconds: 2));
    final c = await card(stackA, 'Offline geändert');
    expect(c['description'], 'alt');
    expect(find.text('Nicht gespeichert'), findsNothing);
  });

  testWidgets('Kommentar ohne Netz behält den Text', (t) async {
    final id = await newCard(stackA, 'Kommentar');
    await openApp(t);
    await openCard(t, stackA, id);
    await t.ensureVisible(field('Kommentar schreiben…'));
    await t.pump(const Duration(milliseconds: 300));
    server.net = Net.offline;
    await t.enterText(field('Kommentar schreiben…'), 'Wichtiger Hinweis');
    await t.testTextInput.receiveAction(TextInputAction.send);
    await t.pump(const Duration(seconds: 2));
    await shot(t, 'kommentar_fehler');
    expect(find.text('Wichtiger Hinweis'), findsOneWidget);
    server.net = Net.ok;
    await t.tap(find.text('OK'));
    await t.pump(const Duration(milliseconds: 500));
    await t.testTextInput.receiveAction(TextInputAction.send);
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Wichtiger Hinweis'), findsOneWidget);
  });

  testWidgets('Schlagwort ohne Netz: Hinweis statt scheinbarem Erfolg',
      (t) async {
    final id = await newCard(stackA, 'Schlagwort');
    final board = await api('GET', '/boards/$boardId');
    final title = (board['labels'] as List).first['title'] as String;
    await openApp(t);
    await openCard(t, stackA, id);
    await t.tap(find.text('Schlagworte'));
    await until(t, () => find.text(title).evaluate().isNotEmpty, 'Auswahl');
    await t.tap(find.text(title));
    await t.pump(const Duration(milliseconds: 300));
    await shot(t, 'schlagworte');
    server.net = Net.offline;
    await t.tap(find.text('Fertig'));
    await until(t, () => find.text('Nicht gespeichert').evaluate().isNotEmpty,
        'Hinweis');
    await t.tap(find.text('OK'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text(title), findsNothing);
    server.net = Net.ok;
    expect(
        (await card(stackA, 'Schlagwort'))['labels'], anyOf(isNull, isEmpty));
  });

  testWidgets('Karte über das Widget öffnen, auch bei offener Karte',
      (t) async {
    final one = await newCard(stackA, 'Widget eins');
    final two = await newCard(stackB, 'Widget zwei');
    final app = await openApp(t);
    Uri link(int card, int stack) =>
        Uri.parse('nextdeck://card?board=$boardId&card=$card&stack=$stack');
    int? shown() {
      final pages = find.byType(CardDetailPage).evaluate();
      return pages.isEmpty
          ? null
          : (pages.last.widget as CardDetailPage).cardId;
    }

    await app.handleDeepLink(link(one, stackA));
    await until(t, () => shown() == one, 'erste Karte');
    await app.handleDeepLink(link(two, stackB));
    await until(t, () => shown() == two, 'zweite Karte');
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(CardDetailPage), findsOneWidget);
    // Karte inzwischen verschoben: Link nennt noch die alte Liste
    await app.handleDeepLink(link(one, stackB));
    await until(t, () => shown() == one, 'verschobene Karte');
    expect(
        (find.byType(CardDetailPage).evaluate().last.widget as CardDetailPage)
            .stackId,
        stackA);
    await shot(t, 'widget_karte');
  });

  testWidgets('Verlorene Antwort legt keine doppelte Karte an', (t) async {
    final app = await openApp(t);
    server.net = Net.lostReply;
    server.log.clear();
    final normal = NextcloudDeckApi.defaultTimeout;
    NextcloudDeckApi.defaultTimeout = const Duration(seconds: 2);
    addTearDown(() => NextcloudDeckApi.defaultTimeout = normal);
    var failed = false;
    await t.runAsync(() => app
        .createCard(boardId: boardId, columnId: stackB, title: 'Doppelt')
        .catchError((_) => failed = true));
    expect(failed, isTrue);
    server.net = Net.ok;
    expect((await cards(stackB)).where((c) => c['title'] == 'Doppelt'),
        hasLength(1));
    // Dasselbe beim Speichern: nach dem ersten Schweigen aufgeben
    final id = (await cards(stackB)).first['id'] as int;
    server.net = Net.lostReply;
    server.log.clear();
    final ok = await t.runAsync(() => app.updateCardAndRefresh(
        boardId: boardId,
        stackId: stackB,
        cardId: id,
        patch: {'title': 'Doppelt'}));
    expect(ok, isFalse);
    expect(server.log, hasLength(1));
  });

  testWidgets('Woanders geleerte Liste ist nach dem Abgleich leer', (t) async {
    final id = await newCard(stackB, 'Verschwindet');
    final app = await openApp(t);
    Iterable<String> titles() => app
        .columnsForBoard(boardId)
        .singleWhere((c) => c.id == stackB)
        .cards
        .map((c) => c.title);
    expect(titles(), contains('Verschwindet'));
    for (final c in await cards(stackB)) {
      await api('DELETE', '/boards/$boardId/stacks/$stackB/cards/${c['id']}');
    }
    expect(id, isPositive);
    final board = app.boards.firstWhere((b) => b.id == boardId);
    await app.refreshColumnsFor(board, forceNetwork: true);
    final afterColumns = titles().toList();
    await app.refreshBoards(forceNetwork: true);
    final afterBoards = titles().toList();
    await app.refreshSingleBoard(boardId);
    expect([afterColumns, afterBoards, titles().toList()],
        [isEmpty, isEmpty, isEmpty]);
  });
}
