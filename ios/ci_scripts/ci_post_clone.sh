#!/bin/bash
# Xcode Cloud: läuft nach dem Klonen und bereitet den Flutter-Build vor.
# Installiert Flutter und CocoaPods und erzeugt Generated.xcconfig, das Plugin-Paket und die Pods.
set -euo pipefail

FLUTTER_VERSION="3.47.4"   # bei einem Flutter-Update hier mitziehen
FLUTTER_DIR="${FLUTTER_DIR:-$HOME/flutter}"
export LANG=en_US.UTF-8    # CocoaPods braucht UTF-8
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1

cd "${CI_PRIMARY_REPOSITORY_PATH:-$(cd "$(dirname "$0")/../.." && pwd)}"

if [ ! -x "$FLUTTER_DIR/bin/flutter" ]; then
  git clone --quiet --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$FLUTTER_DIR"
fi
export PATH="$FLUTTER_DIR/bin:$PATH"
command -v pod >/dev/null || brew install cocoapods

flutter --version
flutter precache --ios
flutter pub get --enforce-lockfile
# Schreibt die Xcode-Einstellungen und führt pod install aus. Gebaut und signiert wird danach von Xcode Cloud.
# App und Widget bekommen dieselbe Build-Nummer, die Xcode Cloud hochzählt.
# Startwert: App Store Connect → Xcode Cloud → Einstellungen → Build-Nummer (über 30).
BUILD_NUMBER="${CI_BUILD_NUMBER:?nur in Xcode Cloud ausführen}"
sed -i '' "s/CURRENT_PROJECT_VERSION = [0-9]*;/CURRENT_PROJECT_VERSION = $BUILD_NUMBER;/" ios/Runner.xcodeproj/project.pbxproj
flutter build ios --config-only --release --no-codesign --build-number="$BUILD_NUMBER"
