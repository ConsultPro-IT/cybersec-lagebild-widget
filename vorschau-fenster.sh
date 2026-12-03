#!/bin/zsh
# Zeichnet die Bereiche des Fensters als PNG (dunkel und hell), ohne App und ohne Netz.
# Aufruf: ./vorschau-fenster.sh <Datenordner | beispiel> <Ausgabeordner> [bereich] [dunkel|hell]
#   beispiel:   erfundene Beispieldaten (tools/beispieldaten.py), nichts aus dem eigenen Netz
#   Datenordner: view.json, guard.json, exposure.json, fluss.json, weltlage.json (Antworten des Lagebilds)
set -e
cd "$(dirname "$0")"
[[ $# -ge 2 ]] || { echo "Aufruf: $0 <Datenordner | beispiel> <Ausgabeordner> [bereich] [dunkel|hell]"; exit 2; }
source tools/konfiguration.sh
konfiguration_laden lose || exit 1
mkdir -p build
DATEN=$1; shift
if [[ "$DATEN" == beispiel ]]; then
  ${PYTHON:-python3} tools/beispieldaten.py build/beispieldaten >/dev/null
  DATEN=build/beispieldaten
fi
swiftc -swift-version 5 -target arm64-apple-macos14.0 -parse-as-library -O \
  Sources/Model.swift Sources/Palette.swift Sources/LandPunkte.swift Sources/Ansichten.swift Sources/Bereich.swift \
  App/Fenster/*.swift build/Konfiguration.swift Vorschau/Fensterbild.swift -o build/fensterbild
./build/fensterbild "$DATEN" "$@"
