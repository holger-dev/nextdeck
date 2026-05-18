import 'package:hive/hive.dart';

/// Account-aware Wrapper um die Hive-Box `nextdeck_cache`.
///
/// Liefert dieselbe Box-API wie [Box] (`get`, `put`, `delete`, `keys`),
/// hängt aber pro Account einen Prefix `${accountId}__` vor jeden Key.
/// Damit kann der bestehende AppState-Code (~90 cache-Aufrufe) unverändert
/// bleiben — die Daten werden je nach aktivem Account in unterschiedlichen
/// Slots gespeichert.
///
/// Globale Keys (Migrations-Flags etc.) sind in [_globalKeys] aufgeführt
/// und werden NICHT geprefixt — das verhindert, dass z. B. ein
/// "multiaccount_migrated_v1"-Flag pro Account neu gesetzt werden müsste.
class AccountScopedCache {
  final Box _box;
  String _scope; // current account id; leer = legacy-Modus

  AccountScopedCache(this._box, [this._scope = '']);

  /// Wechselt den aktiven Account-Scope. Wird beim Account-Switch
  /// aufgerufen — alle nachfolgenden `get`/`put`/`delete` greifen
  /// auf die Keys dieses Accounts zu.
  void setScope(String accountId) {
    _scope = accountId;
  }

  /// Aktueller Scope (= Account-ID, oder leer wenn noch nicht gesetzt).
  String get scope => _scope;

  /// Keys, die *nicht* pro Account getrennt werden sollen.
  /// Migrations-Flags, globale Settings, etc.
  static const Set<String> _globalKeys = {
    'cache_migration_v2',
    'secure_storage_access_v2_done',
    'multiaccount_migrated_v1',
    'cache_multiaccount_keys_migrated_v1',
  };

  String _k(String key) {
    if (_globalKeys.contains(key)) return key;
    if (_scope.isEmpty) return key; // Fallback während Migration/Boot
    return '${_scope}__$key';
  }

  // ---- Box-API-Proxy --------------------------------------------------------

  dynamic get(dynamic key, {dynamic defaultValue}) {
    final k = key is String ? _k(key) : key;
    return _box.get(k, defaultValue: defaultValue);
  }

  Future<void> put(dynamic key, dynamic value) {
    final k = key is String ? _k(key) : key;
    return _box.put(k, value);
  }

  Future<void> delete(dynamic key) {
    final k = key is String ? _k(key) : key;
    return _box.delete(k);
  }

  /// Returnt die Anzahl gelöschter Keys (Hive selbst gibt nur `Future<void>`
  /// zurück, also zählen wir vorher).
  Future<int> deleteAll(Iterable<dynamic> keys) async {
    final mapped =
        keys.map((k) => k is String ? _k(k) : k).toList(growable: false);
    await _box.deleteAll(mapped);
    return mapped.length;
  }

  bool containsKey(dynamic key) {
    final k = key is String ? _k(key) : key;
    return _box.containsKey(k);
  }

  // Iteration nutzt rohe Keys — wenn Caller alle Keys eines Accounts will,
  // muss er selber filtern (oder die neue `keysForScope`-Methode nutzen).
  Iterable get keys => _box.keys;

  /// Liefert alle Keys *des aktuellen Account-Scopes*, ohne den Prefix.
  /// Nützlich für Migrations- oder Cleanup-Routinen.
  Iterable<String> keysForScope() sync* {
    if (_scope.isEmpty) return;
    final prefix = '${_scope}__';
    for (final k in _box.keys) {
      if (k is String && k.startsWith(prefix)) {
        yield k.substring(prefix.length);
      }
    }
  }

  /// Liefert alle Account-IDs (Scopes), die in der Box Daten haben.
  /// Nützlich für die Aggregations-Ansicht.
  Iterable<String> knownScopes() {
    final ids = <String>{};
    for (final k in _box.keys) {
      if (k is String) {
        final idx = k.indexOf('__');
        if (idx > 0) {
          ids.add(k.substring(0, idx));
        }
      }
    }
    return ids;
  }

  // ---- Migration ------------------------------------------------------------

  /// Einmal-Migration: nimmt alle nicht-geprefixten, nicht-globalen Keys
  /// (= Daten vor der Multi-Account-Umstellung) und legt sie unter dem
  /// `${defaultAccountId}__`-Prefix neu an. Die alten Keys werden danach
  /// gelöscht, damit die Box nicht unnötig wächst.
  ///
  /// Returnt die Anzahl migrierter Keys.
  Future<int> migrateLegacyKeysToScope(String defaultAccountId) async {
    final flag = _box.get('cache_multiaccount_keys_migrated_v1');
    if (flag == true) return 0;

    final legacyKeys = <String>[];
    for (final k in _box.keys) {
      if (k is! String) continue;
      if (_globalKeys.contains(k)) continue;
      // bereits geprefixt? (enthält '__' und beginnt mit hex-id) → skip
      if (RegExp(r'^[0-9a-f]{8,}__').hasMatch(k)) continue;
      legacyKeys.add(k);
    }
    for (final k in legacyKeys) {
      final v = _box.get(k);
      await _box.put('${defaultAccountId}__$k', v);
      await _box.delete(k);
    }
    await _box.put('cache_multiaccount_keys_migrated_v1', true);
    return legacyKeys.length;
  }

  /// Direktzugriff auf die unterliegende Box — für Spezialfälle, die
  /// echten globalen Zugriff brauchen (z. B. Cross-Account-Aggregation).
  Box get rawBox => _box;
}
