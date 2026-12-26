import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';

/// Verhalten des Zwischenservers.
enum Net {
  /// Anfragen normal beantworten.
  ok,

  /// Verbindung sofort kappen (Flugmodus, Server weg).
  offline,

  /// Anfrage ausführen, die Antwort aber nie liefern (Funkloch).
  lostReply,
}

/// HTTPS-Endpunkt auf 127.0.0.1 für Tests. Die App spricht nur HTTPS, die
/// Test-Nextcloud nur HTTP: Mit [upstream] wird weitergereicht, mit [stub]
/// antwortet der Test selbst. Nebenbei lassen sich Netzfehler simulieren.
class TestServer {
  TestServer._(this._server, {this.upstream, this.stub}) {
    _server.listen(_handle, onError: (_) {});
  }

  final HttpServer _server;
  final Uri? upstream;
  final Object? Function(String method, String path)? stub;
  final HttpClient _forward = HttpClient();
  final List<String> log = [];
  Net net = Net.ok;

  /// Hält Antworten zurück, bis der Test sie freigibt.
  Completer<void>? gate;

  String get url => 'https://localhost:${_server.port}';

  static Future<TestServer> start(
      {Uri? upstream,
      Object? Function(String method, String path)? stub}) async {
    final server = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4, 0, await _selfSigned());
    return TestServer._(server, upstream: upstream, stub: stub);
  }

  static SecurityContext? _context;

  /// Zertifikat wird je Testlauf erzeugt, damit kein Schlüssel im Repo liegt.
  static Future<SecurityContext> _selfSigned() async {
    final cached = _context;
    if (cached != null) return cached;
    final dir = await Directory.systemTemp.createTemp('nextdeck_tls');
    try {
      final res = await Process.run('openssl', [
        'req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-days', '1', //
        '-subj', '/CN=localhost',
        '-keyout', '${dir.path}/key.pem', '-out', '${dir.path}/cert.pem',
      ]);
      if (res.exitCode != 0) throw StateError('openssl: ${res.stderr}');
      return _context = SecurityContext()
        ..useCertificateChain('${dir.path}/cert.pem')
        ..usePrivateKey('${dir.path}/key.pem');
    } finally {
      await dir.delete(recursive: true);
    }
  }

  Future<void> _handle(HttpRequest req) async {
    final path = req.uri.toString();
    log.add('${req.method} $path');
    try {
      final body = await req.fold<List<int>>([], (a, b) => a..addAll(b));
      if (net == Net.offline) {
        (await req.response.detachSocket(writeHeaders: false)).destroy();
        return;
      }
      final hold = net == Net.lostReply;
      int status;
      List<int> data;
      ContentType? type = ContentType.json;
      final up = upstream;
      if (up == null) {
        final answer = stub!(req.method, req.uri.path);
        status = answer == null ? 404 : 200;
        data = utf8.encode(jsonEncode(answer ?? {'message': 'not found'}));
      } else {
        final out = await _forward.openUrl(req.method, up.resolve(path));
        for (final h in [
          'authorization', 'content-type', 'accept', 'ocs-apirequest', //
          'if-none-match',
        ]) {
          final v = req.headers.value(h);
          if (v != null) out.headers.set(h, v);
        }
        out.contentLength = body.length;
        out.add(body);
        final res = await out.close();
        status = res.statusCode;
        data = await res.fold<List<int>>([], (a, b) => a..addAll(b));
        type = res.headers.contentType;
        final etag = res.headers.value('etag');
        if (etag != null) req.response.headers.set('etag', etag);
      }
      if (hold) return; // Antwort geht verloren
      await gate?.future;
      req.response
        ..statusCode = status
        ..headers.contentType = type
        ..add(data);
      await req.response.close();
    } catch (_) {
      // Gegenseite hat aufgelegt
    }
  }

  Future<void> stop() async {
    _forward.close(force: true);
    await _server.close(force: true);
  }
}

class _TrustLocalhost extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..badCertificateCallback = (_, host, __) => host == 'localhost';
}

/// Frische App-Umgebung: leerer Keychain, leerer Cache, echte HTTP-Aufrufe
/// nur zu localhost.
Future<void> resetApp() async {
  HttpOverrides.global = _TrustLocalhost();
  FlutterSecureStorage.setMockInitialValues({});
  if (Hive.isBoxOpen('nextdeck_cache')) {
    await Hive.box('nextdeck_cache').clear();
  } else {
    Hive.init((await Directory.systemTemp.createTemp('nextdeck_hive')).path);
    await Hive.openBox('nextdeck_cache');
  }
}

/// Echte Schriften, sonst zeigt Flutter im Test nur Kästchen.
Future<void> loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  final dir = Directory('$root/bin/cache/artifacts/material_fonts');
  Future<ByteData> read(String name) async =>
      ByteData.sublistView(await File('${dir.path}/$name').readAsBytes());
  for (final family in [
    'CupertinoSystemText', 'CupertinoSystemDisplay', 'Roboto', //
  ]) {
    final loader = FontLoader(family);
    for (final f in ['Regular', 'Medium', 'Bold']) {
      loader.addFont(read('Roboto-$f.ttf'));
    }
    await loader.load();
  }
  await (FontLoader('packages/cupertino_icons/CupertinoIcons')
        ..addFont(rootBundle
            .load('packages/cupertino_icons/assets/CupertinoIcons.ttf')))
      .load();
}

/// Zugang zur Test-Nextcloud aus der Umgebung. Ohne ihn werden die
/// Server-Tests übersprungen.
class LiveConfig {
  static final String? url = Platform.environment['NEXTDECK_TEST_URL'];
  static final String user =
      Platform.environment['NEXTCLOUD_ADMIN_USER'] ?? 'admin';
  static final String password =
      Platform.environment['NEXTCLOUD_ADMIN_PASSWORD'] ?? '';
  static String? get skip => url == null || password.isEmpty
      ? 'NEXTDECK_TEST_URL und NEXTCLOUD_ADMIN_PASSWORD nicht gesetzt'
      : null;
}
