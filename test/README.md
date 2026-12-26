# Tests

Alle Tests starten die echte App, ohne Simulator und ohne iPhone.

| Datei | Prüft | Braucht |
| --- | --- | --- |
| `account_test.dart` | Kontowechsel, Abmelden, späte Antworten | nichts, nachgestellte Server |
| `display_test.dart` | Layoutfehler in acht Darstellungen | nichts |
| `live_server_test.dart` | Anlegen, Zuweisen, Speichern ohne Netz, Widget-Links | eine Test-Nextcloud mit Deck, `openssl` |
| `widget_test.dart` | Version in App und `pubspec.yaml` gleich | nichts |

```bash
flutter test
```

## Gegen die Test-Nextcloud

Ohne diese Variablen wird `live_server_test.dart` übersprungen:

- `NEXTDECK_TEST_URL`: Adresse, zum Beispiel `http://localhost:18115`
- `NEXTCLOUD_ADMIN_PASSWORD`: Passwort des Benutzers `admin`

Nie eine echte Nextcloud eintragen: Der Test legt ein Board „Autotest …" an und
löscht es am Ende. Er dauert rund zwei Minuten. Auf kleinen Rechnern nichts
anderes daneben laufen lassen, sonst greifen Zeitgrenzen.

Die App erlaubt nur HTTPS. Der Test startet deshalb einen eigenen Zwischenserver
auf `127.0.0.1` mit einem Wegwerf-Zertifikat. Er stellt auch Netzausfälle nach.

## Bilder der Ansichten

`NEXTDECK_SHOTS=/ein/ordner flutter test test/display_test.dart` legt jede Ansicht
als PNG ab. Die Schrift ist dort nicht die von iOS.
