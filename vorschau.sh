#!/bin/zsh
# Baut die Kommandozeilen-Vorschau und rendert die Widget-Ansichten als PNG (ohne Xcode).
# Aufruf: ./vorschau.sh [weltlage.json | beispiel] [Ausgabeordner]
#   beispiel:    erfundene Beispieldaten (tools/beispieldaten.py), nichts aus dem eigenen Netz
#   ohne Angabe: aktuelle Daten vom Lagebild holen (LAGEBILD_URL aus konfiguration.local) und nach build/vorschau schreiben.
set -e
cd "$(dirname "$0")"
source tools/konfiguration.sh
konfiguration_laden lose || exit 1
mkdir -p build
QUELLE=${1:-}
AUS=${2:-build/vorschau}
if [[ "$QUELLE" == beispiel ]]; then
  ${PYTHON:-python3} tools/beispieldaten.py build/beispieldaten >/dev/null
  QUELLE=build/beispieldaten/weltlage.json
elif [[ -z "$QUELLE" ]]; then
  QUELLE=build/weltlage.json
  curl -s -m 8 -o "$QUELLE" "$LAGEBILD_URL/api/weltlage" || { echo "Lagebild nicht erreichbar, nehme Beispieldaten"; ${PYTHON:-python3} tools/beispieldaten.py build/beispieldaten >/dev/null; QUELLE=build/beispieldaten/weltlage.json; }
fi
swiftc -swift-version 5 -target arm64-apple-macos14.0 -parse-as-library -O \
  Sources/Model.swift Sources/Palette.swift Sources/LandPunkte.swift Sources/Ansichten.swift \
  Vorschau/Vorschau.swift -o build/vorschau
./build/vorschau "$QUELLE" "$AUS"
