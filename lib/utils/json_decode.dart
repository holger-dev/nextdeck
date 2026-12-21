import 'dart:convert';
import 'dart:isolate';

/// Dekodiert große Antworten außerhalb des UI-Threads. Die Antwort mit allen
/// Boards und Karten kann mehrere MB haben und ließ die App beim Start
/// kurz hängen.
Future<dynamic> decodeJson(String body) async {
  if (body.length < 200000) return jsonDecode(body);
  return Isolate.run(() => jsonDecode(body));
}
