import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nextdeck/state/app_state.dart';

import 'support/testserver.dart';

/// Zwei Server mit denselben IDs, wie bei jedem frischen Nextcloud üblich.
Object? Function(String, String) fakeDeck(String name) => (method, path) {
      final card = {
        'id': 1, 'title': 'Karte $name', 'stackId': 1, 'order': 0, //
        'description': '', 'labels': [], 'assignedUsers': [],
      };
      final stack = {
        'id': 1, 'title': 'Liste $name', 'boardId': 1, 'order': 0, //
        'cards': [card],
      };
      final board = {
        'id': 1, 'title': 'Board $name', 'color': '1E88E5', //
        'archived': false, 'deletedAt': 0, 'stacks': [stack], 'labels': [],
      };
      if (path.endsWith('/boards')) return [board];
      if (path.endsWith('/boards/1')) return board;
      if (path.endsWith('/stacks/archived')) return [stack];
      if (path.endsWith('/stacks')) return [stack];
      return null;
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TestServer a, b;
  late AppState app;

  setUp(() async {
    await resetApp();
    a = await TestServer.start(stub: fakeDeck('A'));
    b = await TestServer.start(stub: fakeDeck('B'));
    app = AppState();
    await app.setCredentials(
        baseUrl: a.url, username: 'anna', password: 'geheim');
    await app.configureSyncForCurrentAccount();
    expect(app.boards.single.title, 'Board A');
  });

  tearDown(() async {
    await app.signOut();
    app.dispose();
    await a.stop();
    await b.stop();
  });

  Iterable<String> cardTitles() =>
      app.columnsForBoard(1).expand((c) => c.cards).map((c) => c.title);

  test('Konto wechseln zeigt nur Daten des neuen Kontos', () async {
    await app.refreshArchivedCardsForBoard(1);
    expect(app.archivedCardsForBoard(1), isNotEmpty);
    await app.setCredentials(
        baseUrl: b.url, username: 'ben', password: 'geheim');
    expect(app.boards, isEmpty);
    expect(app.archivedCardsForBoard(1), isEmpty,
        reason: 'archivierte Karten des alten Kontos');
    await app.configureSyncForCurrentAccount();
    expect(app.boards.single.title, 'Board B');
    expect(cardTitles(), ['Karte B']);
  });

  test('Abmelden entfernt Zugangsdaten und alle Kopien', () async {
    await app.refreshColumnsFor(app.boards.single);
    await app.signOut();
    final kc = await app.storage.readAll();
    expect(kc.keys, isNot(contains('password')));
    expect(kc.keys, isNot(contains('username')));
    expect(kc.keys, isNot(contains('baseUrl')));
    expect(app.boards, isEmpty);
    expect(cardTitles(), isEmpty);
    final left = app.cache.keys.where((k) =>
        '$k'.startsWith('columns_') || '$k'.contains('etag') || k == 'boards');
    expect(left, isEmpty);
  });

  test('Abmelden und mit demselben Konto neu anmelden', () async {
    await app.signOut();
    await app.setCredentials(
        baseUrl: a.url, username: 'anna', password: 'geheim');
    await app.configureSyncForCurrentAccount();
    expect(app.boards.single.title, 'Board A');
    expect(cardTitles(), ['Karte A']);
  });

  // Antwort kommt erst nach dem Abmelden an
  final requests = <String, Future<void> Function(AppState)>{
    'Boards': (app) => app.refreshBoards(forceNetwork: true),
    'Listen': (app) =>
        app.refreshColumnsFor(app.boards.single, forceNetwork: true),
    'Archiv': (app) => app.refreshArchivedCardsForBoard(1),
    'Einzelboard': (app) => app.refreshSingleBoard(1),
    'Erst-Abgleich': (app) => app.configureSyncForCurrentAccount(),
  };
  for (final entry in requests.entries) {
    test('Späte Antwort (${entry.key}) nach dem Abmelden bleibt ohne Wirkung',
        () async {
      final before = a.log.length;
      a.gate = Completer<void>();
      final running = entry.value(app);
      while (a.log.length == before) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await app.signOut();
      a.gate!.complete();
      await running.timeout(const Duration(seconds: 20));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(app.boards, isEmpty);
      expect(cardTitles(), isEmpty);
      expect(app.archivedCardsForBoard(1), isEmpty);
      expect(app.cache.get('boards'), isNull);
      expect(app.cache.get('columns_1'), isNull);
    });
  }
}
