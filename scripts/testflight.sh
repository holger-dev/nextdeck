#!/bin/bash
# Baut Next Deck (iOS) für TestFlight. Läuft nur auf dem Mac.
#
#   scripts/testflight.sh --nur-archiv   Release-Build OHNE Signatur (prüft nur, ob alles baut)
#   scripts/testflight.sh                signieren und nach build/testflight/export exportieren
#   scripts/testflight.sh --hochladen    signieren und zu App Store Connect hochladen
#
# Voraussetzungen: Xcode mit angemeldetem Apple-Konto (Team STPC9PGU2D), CocoaPods und
# Flutter (.flutter-sdk im Projekt, sonst aus dem PATH). API-Schlüssel sind nicht nötig.
# Version und Build-Nummer kommen aus pubspec.yaml, App und Widget bekommen dieselbe.
# Ist die Nummer bei Apple schon vergeben: BUILD_NUMBER=31 scripts/testflight.sh --hochladen
# Keine Datumsnummern verwenden: Xcode Cloud zählt kleine Zahlen hoch und käme nicht mehr darüber.
set -euo pipefail
cd "$(dirname "$0")/.."

MODE="export"
case "${1:-}" in
  --nur-archiv) MODE="unsigned" ;;
  --hochladen)  MODE="upload" ;;
  "")           ;;
  *) echo "Unbekannte Option: $1" >&2; exit 1 ;;
esac

TEAM="STPC9PGU2D"
OUT="build/testflight"
ARCHIVE="$OUT/NextDeck.xcarchive"
BUILD_NUMBER="${BUILD_NUMBER:-$(sed -n 's/^version: *[0-9.]*+\([0-9]*\).*/\1/p' pubspec.yaml)}"
VERSION="$(sed -n 's/^version: *\([0-9.]*\).*/\1/p' pubspec.yaml)"
FLUTTER="flutter"
[ -x .flutter-sdk/bin/flutter ] && FLUTTER=".flutter-sdk/bin/flutter"
mkdir -p "$OUT"

echo "==> Flutter vorbereiten: Next Deck $VERSION (Build $BUILD_NUMBER), Modus: $MODE"
"$FLUTTER" pub get --enforce-lockfile
"$FLUTTER" build ios --config-only --release --no-codesign \
  --build-name="$VERSION" --build-number="$BUILD_NUMBER"

ARGS=(-workspace ios/Runner.xcworkspace -scheme Runner -configuration Release
  -destination 'generic/platform=iOS' -archivePath "$ARCHIVE"
  MARKETING_VERSION="$VERSION" CURRENT_PROJECT_VERSION="$BUILD_NUMBER")

echo "==> Archiv bauen"
if [ "$MODE" = "unsigned" ]; then
  xcodebuild "${ARGS[@]}" CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO archive
  echo "Fertig (unsigniert): $ARCHIVE"
  exit 0
fi
xcodebuild "${ARGS[@]}" -allowProvisioningUpdates archive

DESTINATION="export"
[ "$MODE" = "upload" ] && DESTINATION="upload"
cat > "$OUT/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>${DESTINATION}</string>
  <key>teamID</key><string>${TEAM}</string>
  <key>signingStyle</key><string>automatic</string>
  <key>uploadSymbols</key><true/>
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict>
</plist>
PLIST

echo "==> Exportieren ($DESTINATION)"
xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportPath "$OUT/export" \
  -exportOptionsPlist "$OUT/ExportOptions.plist" -allowProvisioningUpdates

if [ "$MODE" = "upload" ]; then
  echo "Hochgeladen: Next Deck $VERSION (Build $BUILD_NUMBER). In TestFlight nach der Verarbeitung durch Apple."
else
  echo "Exportiert nach $OUT/export"
fi
