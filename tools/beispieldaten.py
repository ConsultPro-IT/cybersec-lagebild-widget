#!/usr/bin/env python3
"""Erzeugt ERFUNDENE Beispieldaten im Format der fünf Lagebild-Abfragen, die das Widget und das Fenster lesen:

    view.json      (GET /api/view)       Urteil, Zähler, Betrieb, Netz, Internet
    guard.json     (GET /api/guard)      Wächter: Befunde, Datenquellen
    exposure.json  (GET /api/exposure)   Angriffsfläche: Soll gegen Ist je Dienst
    fluss.json     (GET /api/fluss)      Meldungen für meine Geräte (CISA KEV, BSI/CERT-Bund)
    weltlage.json  (GET /api/weltlage)   Angreifer-Adressen der letzten Stunde, mit Ort

Alles hier ist ausgedacht: Geräte, Adressen (192.168.10.x), Kennungen (CVE-2099-…), Zahlen und Orte der Angreifer.
Es stammt nichts aus einem echten Netz. Die Zeitangaben richten sich nach dem Zeitpunkt des Aufrufs, der Zufall ist fest
(gleicher Aufruf, gleiche Bilder).

Aufruf: python3 tools/beispieldaten.py [Ausgabeordner]      (Standard: build/beispieldaten)
"""
import json
import math
import random
import re
import sys
import time
from pathlib import Path

WURZEL = Path(__file__).resolve().parent.parent
AUSGABE = Path(sys.argv[1]) if len(sys.argv) > 1 else WURZEL / "build" / "beispieldaten"
JETZT = time.time()
ZUFALL = random.Random(42)

TAG = 86400


def vor(sekunden: float) -> float:
    return JETZT - sekunden


def datum(tage_zurueck: int) -> str:
    return time.strftime("%Y-%m-%d", time.localtime(JETZT - tage_zurueck * TAG))


def tag_monat(tage_zurueck: int) -> str:
    return time.strftime("%d.%m.", time.localtime(JETZT - tage_zurueck * TAG))


def reihe(n: int, basis: float, schwankung: float, glatt: float = 0.0, einbrueche=()) -> list:
    """Verlaufswerte: Grundwert mit Rauschen, optional gleitend und mit einzelnen Einbrüchen (Index → Wert)."""
    werte, letzter = [], basis
    for i in range(n):
        neu = basis + ZUFALL.uniform(-schwankung, schwankung)
        letzter = glatt * letzter + (1 - glatt) * neu
        werte.append(round(letzter, 1))
    for i, w in einbrueche:
        werte[i] = w
    return werte


# ------------------------------------------------------------------ Weltlage

def land_maske() -> list:
    quelle = (WURZEL / "Sources" / "LandPunkte.swift").read_text(encoding="utf-8")
    return re.findall(r'^\s*"([01]+)",?\s*$', quelle, re.M)


def ist_land(maske: list, lon: float, lat: float) -> bool:
    x = (lon + 180) / 360 * 600
    y = 6 + (82 - lat) / 138 * 230
    i, j = int(x / 3.9), int((y - 6) / 3.9)
    return 0 <= j < len(maske) and 0 <= i < len(maske[j]) and maske[j][i] == "1"


def weltlage() -> dict:
    maske = land_maske()
    # (Länge, Breite, Streuung in Grad, Gewicht): grobe Schwerpunkte, wie sie bei Angriffsstatistiken vorkommen
    herde = [(116, 34, 6, 18), (113, 24, 3, 6), (-77, 39, 4, 9), (-120, 37, 3, 5), (-95, 31, 4, 3), (-46, -23, 4, 7),
             (78, 22, 5, 8), (40, 56, 6, 6), (4, 49, 4, 7), (25, 46, 5, 4), (105, 12, 5, 6), (107, -6, 3, 2),
             (127, 37, 1.5, 4), (139, 36, 2, 1), (32, 40, 4, 3), (28, -26, 3, 1), (150, -34, 3, 1), (-100, 20, 3, 1),
             (-60, -34, 3, 1), (31, 30, 3, 1), (7, 9, 3, 1)]
    gewichte = [h[3] for h in herde]
    # Angriffsart-Index wie im Lagebild: ssh 0, web 1, sip 2, mail 3, bots 4, andere 5
    arten = [0, 3, 4, 1, 5]
    art_gewicht = [0.34, 0.46, 0.08, 0.06, 0.06]
    zellen: dict = {}
    for _ in range(520):
        h = ZUFALL.choices(herde, gewichte)[0]
        for _versuch in range(40):
            lon = round((h[0] + ZUFALL.gauss(0, h[2])) * 2) / 2
            lat = round((h[1] + ZUFALL.gauss(0, h[2] * 0.8)) * 2) / 2
            if ist_land(maske, lon, lat):
                break
        else:
            continue
        typ = ZUFALL.choices(arten, art_gewicht)[0]
        n = 1 + min(11, int(ZUFALL.expovariate(1 / 1.7)))
        zellen[(lon, lat, typ)] = zellen.get((lon, lat, typ), 0) + n
    punkte = [[lon, lat, typ, n] for (lon, lat, typ), n in sorted(zellen.items(), key=lambda kv: -kv[1])]
    je_typ = {t: 0 for t in range(6)}
    for _, _, typ, n in punkte:
        je_typ[typ] += n
    gesamt = sum(je_typ.values())
    return {
        "aus": False, "leer": False, "stand": vor(1500), "alter_s": 1500, "intervall_s": 3600, "laeuft": False, "fehler": None,
        "gesamt": gesamt, "geortet": gesamt,
        "typen": [{"id": "ssh", "name": "SSH", "n": je_typ[0]}, {"id": "web", "name": "Web", "n": je_typ[1]},
                  {"id": "mail", "name": "Mail", "n": je_typ[3]}, {"id": "bots", "name": "Bots", "n": je_typ[4]},
                  {"id": "andere", "name": "Sonstige", "n": je_typ[5]}],
        "laender": [["CN", "China", 17], ["US", "USA", 13], ["BR", "Brasilien", 9], ["IN", "Indien", 8], ["RU", "Russland", 7],
                    ["VN", "Vietnam", 5], ["DE", "Deutschland", 4], ["KR", "Südkorea", 4], ["ID", "Indonesien", 3],
                    ["TR", "Türkei", 3]],
        "punkte": punkte, "luecken": [], "heimat": [10.0, 51.2],
        "quelle": "Beispieldaten, erfunden",
    }


# ------------------------------------------------------------------ view

def messwert(key, label, wert, sev="ok", einheit="%", basis=None, schwankung=3.0):
    b = wert if basis is None else basis
    return {"key": key, "label": label, "value": wert, "unit": einheit, "sev": sev,
            "series": reihe(48, b, schwankung, glatt=0.6)}


def kachel(kid, label, beschreibung, stufe, gesamt, probleme, balken, kennwerte):
    return {"id": kid, "label": label, "desc": beschreibung, "icon": "server", "stufe": stufe, "total": gesamt,
            "auffaellig": len(probleme), "probleme": probleme, "bars": balken, "stats": kennwerte}


def geraet(name, ip, art, bekannt=True, privat=False, hersteller=""):
    mac = "02:00:5E:10:00:%02X" % int(ip.split(".")[-1])
    return {"mac": mac, "ip": ip, "name": name, "known": bekannt, "ignored": False, "private": privat,
            "vendor": hersteller, "kind": art}


def view() -> dict:
    kachelliste = [
        kachel("nas", "NAS", "Dateien, Container, Überwachung", "warn", 42,
               [{"name": "Datensicherung außer Haus", "sev": "warn", "detail": "nicht eingerichtet"}],
               [messwert("nas.cpu", "Prozessor", 24.0, basis=24, schwankung=9), messwert("nas.ram", "Arbeitsspeicher", 58.0, basis=58, schwankung=3),
                messwert("nas.disk", "Datenplatte", 81.0, sev="hint", basis=80, schwankung=0.6)],
               [{"label": "Prüfungen", "value": "42"}, {"label": "Auffällig", "value": "1", "sev": "warn"},
                {"label": "Container", "value": "28"}, {"label": "Laufzeit", "value": "23 Tg."}]),
        kachel("server", "Server", "Rechenserver und Dienste", "ok", 38, [],
               [messwert("server.cpu", "Prozessor", 6.0, basis=6, schwankung=4), messwert("server.ram", "Arbeitsspeicher", 41.0, basis=41, schwankung=2),
                messwert("server.temp", "Temperatur", 52.0, einheit="°C", basis=52, schwankung=3)],
               [{"label": "Prüfungen", "value": "38"}, {"label": "Auffällig", "value": "0", "sev": "ok"}, {"label": "Laufzeit", "value": "11 Tg."}]),
        kachel("dbserver", "Datenbank-Server", "Datenbanken und Sicherungen", "warn", 22,
               [{"name": "Sicherungen", "sev": "warn", "detail": "fehlt oder zu alt: beispiel_db"}],
               [messwert("db.cpu", "Prozessor", 2.0, basis=2, schwankung=2), messwert("db.ram", "Arbeitsspeicher", 66.0, basis=66, schwankung=1.5),
                messwert("db.disk", "Datenplatte", 47.0, basis=46, schwankung=0.5)],
               [{"label": "Prüfungen", "value": "22"}, {"label": "Auffällig", "value": "1", "sev": "warn"}, {"label": "Laufzeit", "value": "6 Tg."}]),
        kachel("minipc", "Mini-PC", "Smart-Home und Sprache", "warn", 15,
               [{"name": "Kernel-Meldungen (14 Tage)", "sev": "warn", "detail": "2 Timeouts des Festplattentreibers, zuletzt vor 3 Std."}],
               [messwert("mini.cpu", "Prozessor", 1.0, basis=1, schwankung=1), messwert("mini.ram", "Arbeitsspeicher", 14.0, basis=14, schwankung=1),
                messwert("mini.temp", "Temperatur", 49.0, einheit="°C", basis=49, schwankung=1.5)],
               [{"label": "Prüfungen", "value": "15"}, {"label": "Auffällig", "value": "1", "sev": "warn"}, {"label": "Laufzeit", "value": "3 Tg."}]),
    ]
    bekannt = [
        geraet("Router", "192.168.10.1", "router"), geraet("Switch", "192.168.10.2", "router"),
        geraet("Access Point", "192.168.10.3", "wifi"), geraet("NAS", "192.168.10.20", "server"),
        geraet("Server", "192.168.10.21", "server"), geraet("Datenbank-Server", "192.168.10.22", "server"),
        geraet("Mini-PC", "192.168.10.23", "server"), geraet("Laptop Büro", "192.168.10.30", "computer"),
        geraet("Desktop-PC", "192.168.10.31", "computer"), geraet("Smartphone A", "192.168.10.40", "phone", privat=True),
        geraet("Smartphone B", "192.168.10.41", "phone", privat=True), geraet("Tablet", "192.168.10.42", "tablet"),
        geraet("Smart-TV", "192.168.10.50", "tv", hersteller="Beispiel"), geraet("Spielkonsole", "192.168.10.51", "console"),
        geraet("Drucker", "192.168.10.60", "printer"), geraet("Saugroboter", "192.168.10.70", "home"),
    ]
    unbekannt = [geraet("Neues-Geraet", "192.168.10.57", "other", bekannt=False),
                 geraet("Unbekanntes-Tablet", "192.168.10.88", "tablet", bekannt=False, privat=True)]
    return {
        "ts": JETZT,
        "lage": {"stufe": "warn", "titel": "Updates ausstehend, Sicherung überfällig",
                 "text": "Auf zwei Rechnern warten Sicherheitsupdates, und die nächtliche Sicherung der Datenbank ist seit drei Tagen "
                         "nicht gelaufen. Ein Fehler im Kernel des NAS wird bereits ausgenutzt, ein Fix liegt bereit.",
                 "source": "ki"},
        "judge": {"ok": True, "age_s": 420, "stale": False, "model": "beispiel/Sprachmodell-8B", "next_in_s": 180},
        "counts": {"ok": 214, "hint": 12, "warn": 5, "crit": 0}, "snoozed_count": 1, "total": 232, "ok_pct": 92,
        "attention": [
            {"key": "k:backup", "titel": "Datenbank: Sicherung fehlt",
             "warum": "Die nächtliche Sicherung von beispiel_db ist seit 3 Tagen nicht erfolgreich. Bei einem Ausfall droht Datenverlust.",
             "handlung": "Prüfen, ob der Dienst läuft und das Sicherungsziel erreichbar ist.", "prioritaet": 9, "stufe": "warn",
             "first_seen": vor(3 * TAG), "hosts": ["Datenbank-Server"]},
            {"key": "k:updates", "titel": "Ausstehende Updates",
             "warum": "Auf Server und Mini-PC liegen 23 Updates bereit, davon 17 für die Sicherheit.",
             "handlung": "Updates einspielen und die Rechner danach neu starten.", "prioritaet": 8, "stufe": "warn",
             "first_seen": vor(2 * TAG), "hosts": ["Server", "Mini-PC"]},
            {"key": "k:platte", "titel": "Datenplatte füllt sich",
             "warum": "Die Datenplatte des NAS ist zu 81 % voll und wächst um etwa 1 % pro Tag. In etwa 19 Tagen ist sie voll.",
             "handlung": "Alte Sicherungen löschen oder die Platte erweitern.", "prioritaet": 6, "stufe": "hint",
             "first_seen": vor(5 * 3600), "hosts": ["NAS"]},
        ],
        "tiles": kachelliste,
        "internet": {"dl": 148.3, "ul": 26.9, "ping": 4.1, "ts": vor(3000), "n": 96, "first_ts": vor(10 * TAG), "sev": "ok",
                     "series_dl": reihe(96, 150, 3, einbrueche=((36, 68.0), (68, 61.0), (79, 12.0))),
                     "series_ul": reihe(96, 27, 0.6, einbrueche=((36, 14.0), (79, 6.0))),
                     "avg_dl": 147.2, "avg_ul": 26.6},
        "net": {"stufe": "hint", "alive": 18, "known": 16, "unknown": 2, "ports_hosts": 9, "scan_age_s": 75,
                "problems": [
                    {"name": "Unbekanntes Geraet im Netz: Neues-Geraet", "sev": "hint",
                     "detail": "192.168.10.57 · MAC 02:00:5E:10:00:39 · erstmals vor 2 Tg."},
                    {"name": "Unbekanntes Geraet im Netz: Unbekanntes-Tablet", "sev": "hint",
                     "detail": "192.168.10.88 · MAC 02:00:5E:10:00:58 · private MAC (typisch Handy/Tablet) · erstmals vor 4 Std."},
                    {"name": "NAS: neuer offener Port 8123 (Smart-Home-Zentrale)", "sev": "hint",
                     "detail": "Port 8123 war bei der Basislinie nicht offen"}]},
        "devices": {"unknown": unbekannt, "alive": bekannt + unbekannt},
        "changes": [
            {"ts": vor(600), "name": "Büro-WLAN", "von": "ok", "nach": "warn", "detail": "online · 8 Geräte · 5 GHz-Funk zu 78 % ausgelastet"},
            {"ts": vor(2400), "name": "Büro-WLAN", "von": "warn", "nach": "ok", "detail": "online · 8 Geräte"},
            {"ts": vor(3 * 3600), "name": "Kernel-Meldungen (14 Tage)", "von": "ok", "nach": "warn",
             "detail": "2 Timeouts des Festplattentreibers, zuletzt vor 3 Std."},
            {"ts": vor(5 * 3600), "name": "Unbekanntes Geraet im Netz: Unbekanntes-Tablet", "von": "neu", "nach": "hint",
             "detail": "192.168.10.88 · private MAC (typisch Handy/Tablet)"},
            {"ts": vor(9 * 3600), "name": "NAS: neuer offener Port 8123 (Smart-Home-Zentrale)", "von": "neu", "nach": "hint",
             "detail": "Port 8123 war bei der Basislinie nicht offen"},
            {"ts": vor(1 * TAG), "name": "Sicherungen", "von": "ok", "nach": "warn", "detail": "fehlt oder zu alt: beispiel_db"},
        ],
        "ops": {"summary": {"ok": 128, "warn": 3, "fail": 0, "off": 0, "unknown": 0, "total": 131}, "pct": 98,
                "hosts": [
                    {"id": "nas", "name": "NAS", "lv": "warn", "label": "41/42", "ok": 41, "total": 42, "up": True, "optional": False},
                    {"id": "server", "name": "Server", "lv": "ok", "label": "", "ok": 38, "total": 38, "up": True, "optional": False},
                    {"id": "dbserver", "name": "Datenbank-Server", "lv": "warn", "label": "21/22", "ok": 21, "total": 22, "up": True, "optional": False},
                    {"id": "minipc", "name": "Mini-PC", "lv": "warn", "label": "14/15", "ok": 14, "total": 15, "up": True, "optional": False},
                    {"id": "netz", "name": "Netz", "lv": "ok", "label": "", "ok": 2, "total": 2, "up": True, "optional": False},
                    {"id": "laptop", "name": "Laptop", "lv": "idle", "label": "aus", "ok": 0, "total": 0, "up": False, "optional": True}],
                "issues": [
                    {"lv": "warn", "name": "Datensicherung außer Haus", "detail": "nicht eingerichtet", "host": "NAS"},
                    {"lv": "warn", "name": "Sicherungen", "detail": "fehlt oder zu alt: beispiel_db", "host": "Datenbank-Server"},
                    {"lv": "warn", "name": "Kernel-Meldungen (14 Tage)", "detail": "2 Timeouts des Festplattentreibers, zuletzt vor 3 Std.",
                     "host": "Mini-PC"}],
                "n_issues": 3},
    }


# ------------------------------------------------------------------ guard

def befund(bid, titel, komp, host, quelle, floor, kev=False, epss=None, sev=None, installiert=None, behoben=None, fix=False,
           aktion="beobachten", cves=(), hinweise=(), detail=None, tage=2, bestaetigt=False, grund=None):
    return {"id": bid, "titel": titel, "komp": komp, "host": host, "quelle": quelle, "floor": floor, "kev": kev, "epss": epss, "sev": sev,
            "installed": installiert, "fixed": behoben, "fix_available": fix, "aktion": aktion, "cves": list(cves),
            "advisories": list(hinweise), "detail": detail, "url": None, "first_seen": vor(tage * TAG),
            "acked": bestaetigt, "ack_reason": grund}


def guard() -> dict:
    kev_cves = ["CVE-2099-10001", "CVE-2099-10002", "CVE-2099-10003", "CVE-2099-10004", "CVE-2099-10005", "CVE-2099-10006"]
    hinweise = [
        {"id": "CVE-2099-10001", "cve": "CVE-2099-10001", "sev": None, "summary": "Beispiel: Ein Fehler im Kernel erlaubt lokal die Ausweitung von Rechten.",
         "patched": "6.1.30", "published": None, "url": None, "kev": True},
        {"id": "CVE-2099-10002", "cve": "CVE-2099-10002", "sev": None, "summary": "Beispiel: Fehlende Prüfung im Netzwerkfilter ermöglicht das Überschreiben von Speicher.",
         "patched": "6.1.41", "published": None, "url": None, "kev": False},
        {"id": "CVE-2099-10003", "cve": "CVE-2099-10003", "sev": None, "summary": "Beispiel: Zugriff auf nicht initialisierten Speicher im Dateisystemtreiber.",
         "patched": "6.1.52", "published": None, "url": None, "kev": False},
    ]
    offen = [
        befund("sec:nas-kernel:kernel", "NAS-Kernel 6.1.20: 12 Kernel-Lücken offen (1 davon ausgenutzt; u. a. CVE-2099-10001)", "NAS-Kernel", "nas", "Kernel",
               "warn", kev=True, epss=0.93, sev="critical", installiert="6.1.20", behoben="6.1.64", fix=True, aktion="update",
               cves=kev_cves, hinweise=hinweise,
               detail="Beispiel: Der Kernel des NAS ist älter als die Version, in der diese Lücken behoben sind. Für eine davon liegen laut CISA bereits Angriffe vor.",
               tage=2),
        befund("sec:inv-server:pending", "Server: 14 ausstehende Updates (9 Sicherheit)", "Server", "server", "Inventar", "warn",
               aktion="update", detail="Wichtig: openssl, libcurl. Auf hold (apt überspringt sie): 2 Pakete.", tage=2),
        befund("sec:inv-minipc:pending", "Mini-PC: 9 ausstehende Updates (8 Sicherheit)", "Mini-PC", "minipc", "Inventar", "warn", aktion="update", tage=2),
        befund("sec:wid:webserver", "BSI/CERT-Bund · Webserver: 4 Meldung(en) betreffen den Webserver (auf dem NAS)", "Webserver", "nas", "BSI WID", "hint",
               epss=0.12, sev="high", aktion="beobachten", tage=6,
               detail="Betroffen: Webserver 1.22.1. Die Meldungen sind allgemein gehalten; geprüft wurde, welche der genannten CVE für die installierte Version noch offen sind."),
        befund("sec:wid:db", "BSI/CERT-Bund · Datenbank: 2 Meldung(en) betreffen die Datenbank", "Datenbank", "dbserver", "BSI WID", "hint",
               epss=0.02, sev="medium", aktion="beobachten", tage=9),
        befund("sec:osv:laufzeit", "Container-Laufzeit 27.0: 1 bekannte Lücken (1 medium)", "Container-Laufzeit", "server", "GHSA", "hint",
               sev="medium", aktion="beobachten", tage=12),
        befund("sec:inv-gateway:pending", "Gateway: 2 ausstehende Updates (0 Sicherheit)", "Gateway", "gateway", "Inventar", "hint", aktion="update", tage=4),
    ]
    bestaetigt = [
        befund("sec:lib:cve", "Beispiel-Bibliothek: CVE-2099-20002 in 2 Image(s)/Host(s) (wird ausgenutzt)", "Beispiel-Bibliothek", "server", "Image", "crit",
               kev=True, aktion="update", cves=["CVE-2099-20002"], tage=20, bestaetigt=True, grund="Nicht betroffen: die betroffene Funktion wird nicht genutzt."),
        befund("sec:wid:drucker", "BSI/CERT-Bund · Druckserver: 1 Meldung(en)", "Druckserver", "netz", "BSI WID", "hint", sev="high",
               tage=30, bestaetigt=True, grund="Der Dienst ist abgeschaltet."),
    ]
    quellen = [{"name": n, "ok": vor(s), "fehler": None} for n, s in
               [("BSI WID", 3600), ("CISA KEV", 3300), ("CVE-Liste", 3500), ("EPSS", 3600), ("GitHub-Advisories", 7200),
                ("OSV", 3600), ("Ubuntu-Sicherheit", 3900), ("endoflife.date", 14400)]]
    return {"ts": JETZT, "zaehler": {"crit": 0, "warn": 3, "hint": 4, "ack": 2}, "befunde": offen + bestaetigt, "quellen": quellen,
            "kev_stand": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(vor(6 * 3600))),
            "takt": {"intervall_s": 3600, "naechster_in_s": 900, "laeuft": False, "letzter_vor_s": 2700, "live": True},
            "lauf": {"ts": vor(2700), "dauer_s": 95.2, "fehler": None}}


# ------------------------------------------------------------------ exposure

def dienst(port, name, soll, soll_text, ist, status, beleg, geprueft=True):
    return {"port": port, "name": name, "soll": soll, "soll_text": soll_text, "ist": ist, "status": status, "beleg": beleg,
            "grund": "", "bekannt": "", "geprueft": vor(1800) if geprueft else None}


def exposure() -> dict:
    anm, off, aus = ("anmeldung", "Anmeldung nötig"), ("offen", "bewusst offen"), ("aus", "abgeschaltet")
    geraete = [
        {"ip": "192.168.10.20", "name": "NAS", "dienste": [
            dienst(22, "SSH", "schluessel", "nur Schlüssel", "ungeprueft", "ungeprueft", "Anmeldeverfahren des SSH-Servers wird nicht geprüft", False),
            dienst(80, "Verwaltungsoberfläche", *anm, "unklar", "unklar", "GET / 307, Umleitung auf /desktop/"),
            dienst(443, "Verwaltungsoberfläche (TLS)", *anm, "anmeldung", "ok", "GET / 302, Umleitung auf /login"),
            dienst(3000, "Dashboard", *off, "offen", "ok", "HTTP 200 ohne Hinweis auf eine Anmeldung"),
            dienst(8080, "Dateimanager", *anm, "anmeldung", "ok", "GET / 302, Umleitung auf /login"),
            dienst(8123, "Smart-Home-Zentrale", *anm, "anmeldung", "ok", "HTTP 401"),
            dienst(8096, "Mediathek", *anm, "nicht_erreichbar", "fehlt", "Verbindung abgelehnt"),
            dienst(9090, "Metriken", *off, "offen", "ok", "HTTP 200 ohne Hinweis auf eine Anmeldung"),
            dienst(5900, "Fernzugriff", *aus, "zu", "ok", "Port geschlossen")]},
        {"ip": "192.168.10.21", "name": "Server", "dienste": [
            dienst(22, "SSH", "schluessel", "nur Schlüssel", "ungeprueft", "ungeprueft", "Anmeldeverfahren des SSH-Servers wird nicht geprüft", False),
            dienst(3000, "Weboberfläche", *anm, "unklar", "unklar", "HTTP 200, Seite lädt; ob der Browser eine Anmeldung zeigt, lässt sich so nicht prüfen"),
            dienst(8000, "Schnittstelle", *anm, "anmeldung", "ok", "HTTP 401"),
            dienst(8088, "Test-Oberfläche", *anm, "offen", "abweichung", "HTTP 200 ohne Hinweis auf eine Anmeldung"),
            dienst(9100, "Messdienst", *off, "offen", "ok", "HTTP 200 ohne Hinweis auf eine Anmeldung")]},
        {"ip": "192.168.10.1", "name": "Router", "dienste": [
            dienst(53, "DNS", "dienst", "bekannter Dienst", "ungeprueft", "ungeprueft", "keine Anmeldeprüfung möglich", False),
            dienst(80, "Router-Oberfläche", *anm, "unklar", "unklar", "HTTP 200, Seite lädt; ob der Browser eine Anmeldung zeigt, lässt sich so nicht prüfen"),
            dienst(443, "Router-Oberfläche (TLS)", *anm, "unklar", "unklar", "HTTP 200, Seite lädt; ob der Browser eine Anmeldung zeigt, lässt sich so nicht prüfen")]},
        {"ip": "192.168.10.2", "name": "Switch", "dienste": [dienst(80, "Oberfläche", *anm, "anmeldung", "ok", "HTTP 401")]},
        {"ip": "192.168.10.3", "name": "Access Point", "dienste": [
            dienst(443, "Oberfläche", *anm, "anmeldung", "ok", "GET / 302, Umleitung auf /login"),
            dienst(22, "SSH", *aus, "zu", "ok", "Port geschlossen")]},
        {"ip": "192.168.10.22", "name": "Datenbank-Server", "dienste": [
            dienst(22, "SSH", "schluessel", "nur Schlüssel", "ungeprueft", "ungeprueft", "Anmeldeverfahren des SSH-Servers wird nicht geprüft", False),
            dienst(1433, "Datenbank", "dienst", "bekannter Dienst", "ungeprueft", "ungeprueft", "keine Anmeldeprüfung möglich", False)]},
        {"ip": "192.168.10.23", "name": "Mini-PC", "dienste": [
            dienst(22, "SSH", "schluessel", "nur Schlüssel", "ungeprueft", "ungeprueft", "Anmeldeverfahren des SSH-Servers wird nicht geprüft", False)]},
    ]
    zaehl = {"geschuetzt": 0, "bewusst_offen": 0, "unklar": 0, "ungeprueft": 0, "fehlt": 0, "abweichungen": 0, "ohne_anmeldung": 0}
    for g in geraete:
        for d in g["dienste"]:
            if d["status"] == "ok" and d["soll"] == "anmeldung":
                zaehl["geschuetzt"] += 1
            elif d["status"] == "ok" and d["soll"] == "offen":
                zaehl["bewusst_offen"] += 1
            elif d["status"] == "unklar":
                zaehl["unklar"] += 1
            elif d["status"] == "ungeprueft":
                zaehl["ungeprueft"] += 1
            elif d["status"] == "fehlt":
                zaehl["fehlt"] += 1
            elif d["status"] == "abweichung":
                zaehl["abweichungen"] += 1
                zaehl["ohne_anmeldung"] += 1
    zaehl.update({"einrichtung_offen": 0, "bekannte_abweichungen": 0, "unerwartet": 0})
    return {"stand_soll": datum(18), "geprueft": vor(1800), "alter_s": 1800, "intervall_s": 1800, "fehler": [], "summe": zaehl, "geraete": geraete}


# ------------------------------------------------------------------ fluss

def fluss() -> dict:
    def einzeln(quelle, titel, tage, kennung, ziele, urteil, text, bewertet=False, zahl=1):
        return {"art": "einzeln", "quelle": quelle, "titel": titel, "zeit": tag_monat(tage), "kennung": kennung, "zahl": zahl,
                "ziele": ziele, "urteil": urteil, "bewertet": bewertet, "text": text}

    def buendel(zahl, von, bis):
        return {"art": "buendel", "quelle": "kev", "titel": f"{zahl} weitere Einträge", "zeit": f"{tag_monat(von)}–{tag_monat(bis)}",
                "zahl": zahl, "ziele": [], "urteil": "grau", "bewertet": False, "text": "Keiner davon betrifft Software in deinem Netz."}

    def bsi(titel, zahl, ziele, urteil, text):
        return {"art": "einzeln", "quelle": "bsi", "titel": titel, "zeit": "30 Tage", "kennung": f"{zahl} Meldungen", "zahl": zahl,
                "ziele": ziele, "urteil": urteil, "bewertet": False, "text": text}

    ereignisse = [
        buendel(9, 34, 26),
        einzeln("kev", "Beispiel GmbH · Webserver", 26, "CVE-2099-30001 (CISA KEV)", ["nas"], "crit", "Nicht betroffen! Von dir bewertet.", bewertet=True),
        buendel(11, 26, 19),
        einzeln("kev", "Beispiel Software · Sprachmodell-Server", 19, "CVE-2099-30002 (CISA KEV)", ["server"], "ok",
                "Bei dir läuft Sprachmodell-Server 1.4.2; der Wächter findet dafür keine offene ausgenutzte Lücke."),
        buendel(21, 19, 12),
        einzeln("kev", "Beispiel Foundation · Kernel", 6, "CVE-2099-10001 (CISA KEV)", ["nas"], "crit",
                "Bei dir läuft Kernel 6.1.20; die Lücke ist dort noch offen (behoben ab 6.1.30)."),
        buendel(7, 5, 1),
        bsi("Webserver (BSI/CERT-Bund)", 14, ["nas"], "hint",
            "Betroffen: Webserver 1.22.1. Die Meldungen sind allgemein gehalten; geprüft wurde, welche der genannten CVE für die installierte Version noch offen sind."),
        bsi("Datenbank (BSI/CERT-Bund)", 4, ["dbserver"], "hint", "Betroffen: Datenbank 11.4.2. Zwei der vier Meldungen betreffen die installierte Version."),
        bsi("Druckserver (BSI/CERT-Bund)", 7, ["netz"], "ok", "Die Meldungen betreffen die installierten Versionen nicht."),
        bsi("Fernzugriff (BSI/CERT-Bund)", 4, ["gateway", "server", "nas"], "hint", "Der Dienst wird nur über Schlüssel angeboten. Von dir bewertet."),
    ]
    return {"aus": False, "stand": vor(3600), "von": datum(35), "bis": datum(0), "komponenten": 24, "gesehen": 96, "fremd": 41, "passend": 55,
            "offen": 6,
            "geraete": [{"id": "nas", "name": "NAS", "komp": 12, "namen": [["Webserver", "1.22.1"], ["Dateimanager", "26.1"]]},
                        {"id": "server", "name": "Server", "komp": 6, "namen": [["Sprachmodell-Server", "1.4.2"]]},
                        {"id": "dbserver", "name": "Datenbank-Server", "komp": 3, "namen": [["Datenbank", "11.4.2"]]},
                        {"id": "gateway", "name": "Gateway", "komp": 2, "namen": [["Fernzugriff", "1.9"]]},
                        {"id": "netz", "name": "Netzgeräte", "komp": 1, "namen": [["Druckserver", "3.0"]]}],
            "ereignisse": ereignisse}


# ------------------------------------------------------------------ schreiben

def main() -> None:
    AUSGABE.mkdir(parents=True, exist_ok=True)
    for name, inhalt in [("view.json", view()), ("guard.json", guard()), ("exposure.json", exposure()), ("fluss.json", fluss()),
                         ("weltlage.json", weltlage())]:
        text = json.dumps(inhalt, ensure_ascii=False, indent=1).replace(" %", "\u00a0%") + "\n"   # kein Zeilenumbruch zwischen Zahl und %
        (AUSGABE / name).write_text(text, encoding="utf-8")
        print(f"geschrieben: {AUSGABE / name}")


if __name__ == "__main__":
    main()
