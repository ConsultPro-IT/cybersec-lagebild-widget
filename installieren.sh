#!/bin/zsh
# Kopiert die App als „CyberSec-Lagebild.app“ nach ~/Applications und meldet die Widget-Erweiterung beim System an.
# Die Bundle-Kennungen kommen aus konfiguration.local (KENNUNG_PRAEFIX). Bleiben sie unverändert, bleibt ein schon
# platziertes Widget auf dem Schreibtisch erhalten.
# Rückgängig: ./installieren.sh entfernen
set -e
cd "$(dirname "$0")"
source tools/konfiguration.sh
konfiguration_laden streng || exit 1

ZIEL="$HOME/Applications/CyberSec-Lagebild.app"
ALT="$HOME/Applications/LagebildWelt.app"   # früherer Name, wird beim Installieren mit entfernt, falls vorhanden
LSREG=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

# Entfernt eine installierte Fassung samt Anmeldung beim System
abmelden() {
  local app="$1"
  [[ -d "$app" ]] || return 0
  pluginkit -r "$app/Contents/PlugIns/LagebildWelt-Widget.appex" 2>/dev/null || true
  $LSREG -u "$app" 2>/dev/null || true
  rm -rf "$app"
  echo "Entfernt: $app"
}

if [[ "${1:-}" == "entfernen" ]]; then
  abmelden "$ZIEL"; abmelden "$ALT"
  exit 0
fi

[[ -d build/LagebildWelt.app ]] || { echo "Erst ./build.sh ausführen"; exit 1; }
mkdir -p "$HOME/Applications"
abmelden "$ALT"
rm -rf "$ZIEL"
cp -R build/LagebildWelt.app "$ZIEL"
$LSREG -f "$ZIEL"
pluginkit -a "$ZIEL/Contents/PlugIns/LagebildWelt-Widget.appex"
echo "Installiert: $ZIEL"
pluginkit -m -v -i "$KENNUNG_PRAEFIX.lagebildwelt.widget" || true
