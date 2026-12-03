#!/bin/zsh
# Baut LagebildWelt.app (Host-App plus Widget-Extension) nur mit den Command Line Tools, ohne Xcode.
# Signiert ad hoc (ohne Entwickleridentität). Aufruf: ./build.sh
# Vorher einmal konfiguration.beispiel nach konfiguration.local kopieren und anpassen (Adresse des Lagebilds, Kennungs-Präfix).
set -e
cd "$(dirname "$0")"
source tools/konfiguration.sh
konfiguration_laden streng || exit 1

NAME=LagebildWelt
APP=build/$NAME.app
EXT=$APP/Contents/PlugIns/$NAME-Widget.appex
ZIEL=arm64-apple-macos14.0
VERSION=4

# Land-Punktraster nur neu rechnen, wenn es fehlt oder die Quelle neuer ist (braucht Python 3 mit numpy)
if [[ ! -f Sources/LandPunkte.swift || data/karte_land.js -nt Sources/LandPunkte.swift ]]; then
  ${PYTHON:-python3} -I tools/land_punkte.py >/dev/null
fi
# App-Icon (steht in der Widget-Galerie links neben dem App-Namen), erzeugt mit tools/symbol.sh
[[ -f App/AppIcon.icns ]] || tools/symbol.sh >/dev/null

rm -rf $APP && mkdir -p $APP/Contents/MacOS $APP/Contents/Resources $EXT/Contents/MacOS
cp App/AppIcon.icns $APP/Contents/Resources/AppIcon.icns

# Widget-Extension
swiftc -swift-version 5 -target $ZIEL -parse-as-library -application-extension -O \
  -Xlinker -e -Xlinker _NSExtensionMain \
  Sources/Model.swift Sources/Palette.swift Sources/LandPunkte.swift Sources/Ansichten.swift Sources/Bereich.swift \
  Sources/Quelle.swift Sources/Widget.swift build/Konfiguration.swift \
  -o $EXT/Contents/MacOS/$NAME-Widget

# Host-App mit dem Fenster (Seitenleiste, sechs Bereiche); teilt Modell, Palette, Karte und Bereiche mit dem Widget
swiftc -swift-version 5 -target $ZIEL -parse-as-library -O \
  Sources/Model.swift Sources/Palette.swift Sources/LandPunkte.swift Sources/Ansichten.swift Sources/Bereich.swift \
  App/HostApp.swift App/Fenster/*.swift build/Konfiguration.swift \
  -o $APP/Contents/MacOS/$NAME

cat > $EXT/Contents/Info.plist <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>$KENNUNG_PRAEFIX.lagebildwelt.widget</string>
<key>CFBundleExecutable</key><string>$NAME-Widget</string>
<key>CFBundleName</key><string>CyberSec-Lagebild Widget</string>
<key>CFBundleDisplayName</key><string>CyberSec-Lagebild</string>
<key>CFBundlePackageType</key><string>XPC!</string>
<key>CFBundleVersion</key><string>$VERSION</string>
<key>CFBundleShortVersionString</key><string>0.1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSAppTransportSecurity</key><dict><key>NSAllowsLocalNetworking</key><true/></dict>
<key>NSLocalNetworkUsageDescription</key><string>Das Widget holt die Angriffsdaten vom Lagebild im lokalen Netz.</string>
<key>NSExtension</key><dict><key>NSExtensionPointIdentifier</key><string>com.apple.widgetkit-extension</string></dict>
</dict></plist>
PL

cat > $APP/Contents/Info.plist <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>$KENNUNG_PRAEFIX.lagebildwelt</string>
<key>CFBundleExecutable</key><string>$NAME</string>
<key>CFBundleName</key><string>CyberSec-Lagebild</string>
<key>CFBundleDisplayName</key><string>CyberSec-Lagebild</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>$VERSION</string>
<key>CFBundleShortVersionString</key><string>0.1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSPrincipalClass</key><string>NSApplication</string>
<key>NSHighResolutionCapable</key><true/>
<key>CFBundleURLTypes</key><array><dict>
<key>CFBundleURLName</key><string>$KENNUNG_PRAEFIX.lagebildwelt</string>
<key>CFBundleURLSchemes</key><array><string>cybersec-lagebild</string></array>
</dict></array>
<key>NSAppTransportSecurity</key><dict><key>NSAllowsLocalNetworking</key><true/></dict>
<key>NSLocalNetworkUsageDescription</key><string>CyberSec-Lagebild holt die Daten vom Lagebild im lokalen Netz.</string>
</dict></plist>
PL

# Sandbox mit Netzwerk-Client für die Extension (Widgets laufen immer in der Sandbox)
cat > build/ext.entitlements <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>com.apple.security.app-sandbox</key><true/>
<key>com.apple.security.network.client</key><true/>
</dict></plist>
PL

codesign --force -s - --entitlements build/ext.entitlements $EXT
codesign --force -s - $APP
codesign --verify --deep --strict $APP
echo "Gebaut und ad hoc signiert: $APP"
