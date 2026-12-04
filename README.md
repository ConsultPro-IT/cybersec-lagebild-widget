# CyberSec-Lagebild für macOS

Ein Desktop-Widget und ein Fenster für den Mac, die ein **Lagebild zur Sicherheit des eigenen Netzes** zeigen: wer von draußen
anklopft, welche Schwachstellen offen sind, was im Heimnetz auffällt und was die Systeme melden.

Das Widget zeigt die Weltkarte der Angreifer-Adressen der letzten Stunde. Ein Klick darauf öffnet das Fenster mit sechs Bereichen.
Gebaut ist alles **ohne Xcode**, nur mit den Command Line Tools von Apple.

| Widget (mittel) | Widget (groß, hell) |
|---|---|
| ![Widget mittel](docs/bilder/widget-mittel-dunkel.png) | ![Widget groß](docs/bilder/widget-gross-hell.png) |

![Widget extragroß](docs/bilder/widget-extragross-dunkel.png)

> **Wichtig vorab:** Die App zeigt keine eigenen Messungen. Sie liest die Daten eines **Lagebild-Dienstes** im eigenen Netz
> (fünf einfache JSON-Abfragen, siehe [Datenformat](#datenformat)). Den Lagebild-Dienst samt Dashboard gibt es im Schwester-Repository
> [**cybersec-lagebild**](https://github.com/ConsultPro-IT/cybersec-lagebild); er ist nicht Teil dieses Repositories.
> Alle Bilder hier stammen aus **erfundenen Beispieldaten** ([`tools/beispieldaten.py`](tools/beispieldaten.py)).
>
> Acht weitere Desktop-Widgets für den Mac (Kalender, Wetter, Lage-Ampel, Infrastruktur, Netz und Internet, KI-Werkstatt, Morgenbriefing) gibt es im Repository
> [**cybersec-mywidgets**](https://github.com/ConsultPro-IT/cybersec-mywidgets).

## Das Fenster

Die Seitenleiste hat sechs Bereiche. Das Fenster holt alle 60 Sekunden neue Daten, solange es offen ist, und schreibt nichts zurück.

| Bereich | Inhalt |
|---|---|
| **Übersicht** | Gesamturteil mit Begründung, aktiv ausgenutzte Lücken (CISA KEV) rot hervorgehoben, Zähler, was Aufmerksamkeit braucht (mit Empfehlung), letzte Änderungen |
| **Angriffe** | Animierte Weltkarte (Wiedergabe der letzten Stunde), Angriffsarten mit Erklärung, Herkunft |
| **Schwachstellen** | Befunde des Wächters, aufklappbar mit CVEs und Fix-Version, Meldungen für die eigenen Geräte, bestätigte Befunde, Zustand der Datenquellen |
| **Netz** | Unbekannte Geräte, alle Geräte im Netz, Internetanschluss mit Verlauf |
| **Systeme** | Prüfungen je Rechner, Auslastung mit Verlauf, was auffällt |
| **Angriffsfläche** | Soll gegen Ist je Dienst und Gerät, Dienste ohne Anmeldung rot |

![Übersicht](docs/bilder/fenster-uebersicht-dunkel.png)
![Angriffe](docs/bilder/fenster-angriffe-dunkel.png)
![Schwachstellen](docs/bilder/fenster-schwachstellen-dunkel.png)

<details><summary>Netz, Systeme, Angriffsfläche und der helle Modus</summary>

![Netz](docs/bilder/fenster-netz-dunkel.png)
![Systeme](docs/bilder/fenster-systeme-dunkel.png)
![Angriffsfläche](docs/bilder/fenster-angriffsflaeche-dunkel.png)
![Übersicht hell](docs/bilder/fenster-uebersicht-hell.png)

</details>

Bedienung: ⌘1 bis ⌘6 wechseln den Bereich, ⌘R holt die Daten neu. Schließt man das Fenster, beendet sich die App; das Widget startet sie
beim nächsten Klick wieder. Die Karte in „Angriffe“ lässt sich anhalten und hält von selbst an, wenn in macOS „Bewegung reduzieren“ aktiv ist.

## Voraussetzungen

- Mac mit Apple-Chip, macOS 14 oder neuer (gebaut und getestet unter macOS 27 mit Swift 6.4; ältere macOS-Versionen und Intel-Macs sind ungetestet)
- Command Line Tools: `xcode-select --install` (**Xcode wird nicht gebraucht**)
- Ein erreichbarer Lagebild-Dienst, siehe [Datenformat](#datenformat)
- Nur zum Neuberechnen des Kartenrasters (`data/karte_land.js` ändern): Python 3 mit `numpy`. Das fertige Raster liegt im Repository.

## Bauen und installieren

```sh
git clone https://github.com/ConsultPro-IT/cybersec-lagebild-widget.git
cd cybersec-lagebild-widget

cp konfiguration.beispiel konfiguration.local   # Adresse des Lagebilds und Kennungs-Präfix eintragen
./build.sh                                       # baut build/LagebildWelt.app, ad hoc signiert
./installieren.sh                                # kopiert nach ~/Applications und meldet das Widget an
```

Danach: Rechtsklick auf den Schreibtisch, **Widgets bearbeiten**, in der Galerie **CyberSec-Lagebild** wählen und platzieren.
Entfernen: `./installieren.sh entfernen`.

Beim ersten Start der App fragt macOS, ob sie sich mit Geräten im lokalen Netzwerk verbinden darf. Das muss erlaubt werden, sonst zeigt
das Fenster „Lagebild nicht erreichbar“.

### Konfiguration (`konfiguration.local`)

| Wert | Bedeutung |
|---|---|
| `LAGEBILD_URL` | Adresse des Lagebild-Dienstes, zum Beispiel `http://lagebild.local:7073`. Unverschlüsseltes `http` erlaubt macOS nur im lokalen Netz (IP-Adresse oder Name auf `.local`), sonst `https` verwenden. |
| `KENNUNG_PRAEFIX` | Kennungs-Präfix in umgekehrter Domain-Schreibweise, zum Beispiel `io.github.meinname`. Daraus entstehen `<Präfix>.lagebildwelt` und `<Präfix>.lagebildwelt.widget`. Wer ihn später ändert, muss das Widget neu hinzufügen. |

Die Datei steht in `.gitignore`. Aus ihr erzeugt `tools/konfiguration.sh` die Datei `build/Konfiguration.swift`, die in Widget und App einkompiliert wird.

## Datenformat

Der Lagebild-Dienst muss diese fünf Adressen ohne Anmeldung per `GET` beantworten (JSON). Gelesen wird tolerant: Fehlt ein Feld, bleibt die
Anzeige leer, statt zu brechen. Vollständige Beispielantworten liegen in [`docs/beispieldaten`](docs/beispieldaten), die gelesenen Felder
stehen in [`App/Fenster/Daten.swift`](App/Fenster/Daten.swift) und [`Sources/Model.swift`](Sources/Model.swift).

| Abfrage | Verwendung | Wichtige Felder |
|---|---|---|
| `/api/weltlage` | Widget, Bereich Angriffe | `gesamt`, `typen[{id,name,n}]`, `laender[[code,name,prozent]]`, `punkte[[länge,breite,typ,anzahl]]`, `heimat[länge,breite]`, `stand` |
| `/api/view` | Übersicht, Netz, Systeme | `lage{stufe,titel,text,source}`, `judge`, `counts{ok,hint,warn,crit}`, `attention[]`, `tiles[]`, `internet`, `net`, `devices`, `changes[]`, `ops` |
| `/api/guard` | Schwachstellen | `zaehler`, `befunde[]` (Titel, `floor`, `kev`, `epss`, `installed`, `fixed`, `cves`, `advisories`, `acked`), `quellen[]`, `takt` |
| `/api/exposure` | Angriffsfläche | `summe{…}`, `geraete[{name,ip,dienste[{port,name,soll,ist,status,beleg}]}]` |
| `/api/fluss` | Schwachstellen (Meldungen) | `gesehen`, `fremd`, `passend`, `offen`, `geraete[]`, `ereignisse[]` |

Stufen heißen `ok`, `hint`, `warn`, `crit`. Die Angriffsart der Punkte ist ein Index: `ssh` 0, `web` 1, `sip` 2, `mail` 3, `bots` 4, `andere` 5.
Das Lagebild selbst (Webseite, Kern und Dashboard) liegt im Repository [cybersec-lagebild](https://github.com/ConsultPro-IT/cybersec-lagebild).

## Ohne Netz ausprobieren

Die Vorschau zeichnet Widget und Fenster als PNG, ohne App und ohne Lagebild-Dienst. Mit `beispiel` kommen erfundene Daten zum Einsatz:

```sh
./vorschau.sh beispiel build/bilder-widget            # Widget in drei Größen, dunkel und hell
./vorschau-fenster.sh beispiel build/bilder-fenster   # alle sechs Bereiche, dunkel und hell
./vorschau-fenster.sh <Ordner mit den fünf JSON-Dateien> build/bilder-fenster angriffe dunkel
```

Die installierte App kann sich auch selbst prüfen: `LagebildWelt --selbsttest bild.png --bereich schwachstellen` holt die echten Daten, meldet,
was angekommen ist, und zeichnet den Bereich in ein PNG.

## Aufbau

```
Sources/          Teile für Widget und App: Datenmodell der Karte, Farben, Karte, Widget, Bereiche
App/HostApp.swift Einstieg der App (ein Fenster, URL-Schema, Selbsttest)
App/Fenster/      das Fenster: Rahmen, Seitenleiste, die sechs Bereiche, Abruf, Bausteine, Farbwelt
Vorschau/         Kommandozeilen-Werkzeuge: Widget- und Fensterbilder, App-Symbol
tools/            Kartenraster, Beispieldaten, App-Symbol, Konfiguration
data/             Land der Weltkarte (Natural Earth, TopoJSON)
docs/             Bilder und Beispielantworten für diese README
```

Das Widget öffnet `cybersec-lagebild://angriffe`; die App ist für das URL-Schema `cybersec-lagebild` angemeldet und springt in den genannten Bereich
(`uebersicht`, `angriffe`, `schwachstellen`, `netz`, `systeme`, `angriffsflaeche`).

## Technische Hinweise

- **Ohne Xcode gebaut:** `swiftc` baut Widget-Erweiterung und App direkt, `build.sh` schreibt die Info.plist-Dateien und signiert ad hoc
  (`codesign -s -`). Es gibt keine Entwickleridentität, keine Notarisierung und keine App Groups. Wer die App weitergeben will, muss selbst signieren.
- **Widgets sind Standbilder.** Das System aktualisiert sie nach eigenem Takt (hier: Wunsch alle 20 Minuten); eine Animation gibt es nur im Fenster.
- **`@State` geht mit den Command Line Tools nicht:** Das SwiftUI-Makro-Plugin fehlt. Der Code nutzt stattdessen `@StateObject` mit einem kleinen
  Beobachtungsobjekt (`Schalter` in `App/Fenster/Bausteine.swift`).
- **Netzzugriff:** Die Widget-Erweiterung läuft in der Sandbox (`com.apple.security.network.client`). `NSAllowsLocalNetworking` erlaubt `http` im lokalen Netz.
- Die Texte der Oberfläche sind Deutsch.

## Datenquellen und Lizenzen

- Code: [MIT](LICENSE)
- Weltkarte: abgeleitet aus [Natural Earth](https://www.naturalearthdata.com) (gemeinfrei)
- Die Angreifer-Adressen im echten Betrieb stammen von [blocklist.de](https://www.blocklist.de) (Meldungen freiwilliger Server, überwiegend Europa).
  Die Ortung nach IP-Adresse macht [DB-IP.com](https://db-ip.com) („IP to City Lite“, Lizenz CC BY 4.0). Beides steht aus diesem Grund
  in der Fußzeile des Widgets und im Bereich „Angriffe“. Die Karte ist eine Stichprobe, keine Weltsumme, und die Orte sind ungefähr.
- Meldungen für die Geräte: CISA Known Exploited Vulnerabilities, BSI/CERT-Bund

Dies ist ein privates Projekt ohne Gewähr. Das Fenster ersetzt keine Sicherheitsprüfung.
