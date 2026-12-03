# Wird von build.sh, installieren.sh und den Vorschau-Skripten eingelesen (source), nicht direkt ausgeführt.
# Aufrufen im Projektordner (cd vorher):  konfiguration_laden streng   oder   konfiguration_laden lose
#
# Liest konfiguration.local. Fehlt sie, bricht "streng" ab (Bauen und Installieren), "lose" nimmt die Werte aus
# konfiguration.beispiel (Vorschau-Bilder brauchen keine echte Adresse).
# Setzt LAGEBILD_URL und KENNUNG_PRAEFIX und schreibt build/Konfiguration.swift, das in Widget und App einkompiliert wird.

konfiguration_laden() {
  local modus=${1:-lose}
  if [[ -f konfiguration.local ]]; then
    source konfiguration.local
  elif [[ "$modus" == streng ]]; then
    print -u2 "konfiguration.local fehlt. Anlegen mit:  cp konfiguration.beispiel konfiguration.local  und dann Adresse und Kennung eintragen."
    return 1
  else
    source konfiguration.beispiel
  fi

  LAGEBILD_URL=${LAGEBILD_URL%/}
  if [[ "$LAGEBILD_URL" != http://?* && "$LAGEBILD_URL" != https://?* ]] || [[ "$LAGEBILD_URL" == *[\"\\\ ]* ]]; then
    print -u2 "LAGEBILD_URL muss eine http- oder https-Adresse ohne Leerzeichen und Anführungszeichen sein (jetzt: '$LAGEBILD_URL')."
    return 1
  fi
  if [[ -z "$KENNUNG_PRAEFIX" || "$KENNUNG_PRAEFIX" == *[^A-Za-z0-9.-]* ]]; then
    print -u2 "KENNUNG_PRAEFIX darf nur Buchstaben, Ziffern, Punkte und Bindestriche enthalten (jetzt: '$KENNUNG_PRAEFIX')."
    return 1
  fi

  mkdir -p build
  cat > build/Konfiguration.swift <<SW
import Foundation

// Erzeugt von tools/konfiguration.sh aus konfiguration.local. Nicht von Hand ändern, nicht einchecken.
enum Konfiguration {
    /// Adresse des Lagebilds (ohne abschließenden Schrägstrich)
    static let lagebildURL = URL(string: "$LAGEBILD_URL")!
}
SW
}
