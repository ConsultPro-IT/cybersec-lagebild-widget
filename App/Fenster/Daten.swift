import Foundation

// Datenmodell des Fensters. Gelesen werden fünf Endpunkte des Lagebilds (ohne Anmeldung):
// /api/view (Urteil, Betrieb, Netz, Internet), /api/guard (Wächter), /api/exposure (Angriffsfläche),
// /api/fluss (Meldungen für meine Geräte) und /api/weltlage (Angriffskarte).
// Alle Felder sind optional und werden beim Lesen aus snake_case umgewandelt; fehlt etwas, bleibt die Anzeige leer statt zu brechen.

// MARK: - /api/view

struct Urteil: Decodable {
    var stufe: String?
    var titel: String?
    var text: String?
    var source: String?
}

struct Richter: Decodable {
    var ok: Bool?
    var ageS: Double?
    var stale: Bool?
    var model: String?
    var nextInS: Double?
}

struct Zaehler: Decodable {
    var ok: Int?
    var hint: Int?
    var warn: Int?
    var crit: Int?
}

struct Aufmerksamkeit: Decodable, Identifiable {
    var key: String?
    var titel: String?
    var warum: String?
    var handlung: String?
    var prioritaet: Double?
    var stufe: String?
    var firstSeen: Double?
    var hosts: [String]?
    var id: String { key ?? titel ?? "?" }
}

struct Problem: Decodable {
    var name: String?
    var sev: String?
    var detail: String?
}

struct Messwert: Decodable {
    var key: String?
    var label: String?
    var value: Double?
    var unit: String?
    var sev: String?
    var series: [Double]?
}

struct Kennwert: Decodable {
    var label: String?
    var value: String?
    var sev: String?
}

struct Kachel: Decodable, Identifiable {
    var id: String
    var label: String?
    var desc: String?
    var stufe: String?
    var total: Int?
    var auffaellig: Int?
    var probleme: [Problem]?
    var bars: [Messwert]?
    var stats: [Kennwert]?
}

struct Internet: Decodable {
    var dl: Double?
    var ul: Double?
    var ping: Double?
    var ts: Double?
    var n: Int?
    var firstTs: Double?
    var sev: String?
    var seriesDl: [Double]?
    var seriesUl: [Double]?
    var avgDl: Double?
    var avgUl: Double?
}

struct NetzLage: Decodable {
    var stufe: String?
    var alive: Int?
    var known: Int?
    var unknown: Int?
    var portsHosts: Int?
    var scanAgeS: Double?
    var problems: [Problem]?
}

struct Geraet: Decodable, Identifiable {
    var mac: String?
    var ip: String?
    var name: String?
    var known: Bool?
    var istPrivat: Bool?
    var vendor: String?
    var kind: String?
    var id: String { mac ?? ip ?? name ?? "?" }

    enum CodingKeys: String, CodingKey {
        case mac, ip, name, known, vendor, kind
        case istPrivat = "private"
    }
}

struct Geraeteliste: Decodable {
    var unknown: [Geraet]?
    var alive: [Geraet]?
}

struct Aenderung: Decodable, Identifiable {
    var ts: Double?
    var name: String?
    var von: String?
    var nach: String?
    var detail: String?
    var id: String { "\(ts ?? 0)|\(name ?? "")" }
}

struct BetriebSumme: Decodable {
    var ok: Int?
    var warn: Int?
    var fail: Int?
    var off: Int?
    var unknown: Int?
    var total: Int?
}

struct BetriebHost: Decodable, Identifiable {
    var id: String
    var name: String?
    var lv: String?
    var label: String?
    var ok: Int?
    var total: Int?
    var up: Bool?
    var optional: Bool?
}

struct BetriebProblem: Decodable, Identifiable {
    var lv: String?
    var name: String?
    var detail: String?
    var host: String?
    var id: String { "\(host ?? "")|\(name ?? "")" }
}

struct Betrieb: Decodable {
    var summary: BetriebSumme?
    var pct: Double?
    var hosts: [BetriebHost]?
    var issues: [BetriebProblem]?
    var nIssues: Int?
}

struct LageView: Decodable {
    var ts: Double?
    var lage: Urteil?
    var judge: Richter?
    var counts: Zaehler?
    var snoozedCount: Int?
    var total: Int?
    var okPct: Double?
    var attention: [Aufmerksamkeit]?
    var tiles: [Kachel]?
    var internet: Internet?
    var net: NetzLage?
    var devices: Geraeteliste?
    var changes: [Aenderung]?
    var ops: Betrieb?
}

// MARK: - /api/guard (Wächter)

struct Advisory: Decodable, Identifiable {
    var id: String?
    var cve: String?
    var summary: String?
    var patched: String?
    var kev: Bool?
    var kennung: String { cve ?? id ?? "?" }
}

struct Befund: Decodable, Identifiable {
    var id: String
    var titel: String?
    var komp: String?
    var host: String?
    var quelle: String?
    var floor: String?
    var kev: Bool?
    var epss: Double?
    var sev: String?
    var installed: String?
    var fixed: String?
    var fixAvailable: Bool?
    var aktion: String?
    var cves: [String]?
    var advisories: [Advisory]?
    var detail: String?
    var url: String?
    var firstSeen: Double?
    var acked: Bool?
    var ackReason: String?
}

struct Datenquelle: Decodable, Identifiable {
    var name: String?
    var ok: Double?
    var fehler: String?
    var id: String { name ?? "?" }
}

struct WaechterZaehler: Decodable {
    var crit: Int?
    var warn: Int?
    var hint: Int?
    var ack: Int?
}

struct WaechterTakt: Decodable {
    var intervallS: Double?
    var naechsterInS: Double?
    var laeuft: Bool?
    var letzterVorS: Double?
}

struct WaechterLauf: Decodable {
    var ts: Double?
    var dauerS: Double?
    var fehler: String?
}

struct UgosStand: Decodable {
    var installiert: String?
    var neueste: String?
    var update: Bool?
    var hinweis: String?
}

struct Waechter: Decodable {
    var zaehler: WaechterZaehler?
    var befunde: [Befund]?
    var quellen: [Datenquelle]?
    var kevStand: String?
    var takt: WaechterTakt?
    var lauf: WaechterLauf?
    var ugos: UgosStand?
}

// MARK: - /api/exposure (Angriffsfläche)

struct Dienst: Decodable, Identifiable {
    var port: Int?
    var name: String?
    var soll: String?
    var sollText: String?
    var ist: String?
    var status: String?
    var beleg: String?
    var geprueft: Double?
    var id: String { "\(port ?? 0)|\(name ?? "")" }
}

struct FlaechenGeraet: Decodable, Identifiable {
    var ip: String?
    var name: String?
    var dienste: [Dienst]?
    var id: String { ip ?? name ?? "?" }
}

struct FlaechenSumme: Decodable {
    var ohneAnmeldung: Int?
    var einrichtungOffen: Int?
    var geschuetzt: Int?
    var bewusstOffen: Int?
    var abweichungen: Int?
    var bekannteAbweichungen: Int?
    var unklar: Int?
    var ungeprueft: Int?
    var fehlt: Int?
    var unerwartet: Int?
}

struct Angriffsflaeche: Decodable {
    var standSoll: String?
    var geprueft: Double?
    var summe: FlaechenSumme?
    var geraete: [FlaechenGeraet]?
}

// MARK: - /api/fluss (Meldungen für meine Geräte)

struct Ereignis: Decodable, Identifiable {
    var art: String?
    var quelle: String?
    var titel: String?
    var zeit: String?
    var kennung: String?
    var zahl: Int?
    var ziele: [String]?
    var urteil: String?
    var bewertet: Bool?
    var text: String?
    var id: String { "\(zeit ?? "")|\(titel ?? "")|\(kennung ?? "")" }
}

struct FlussGeraet: Decodable, Identifiable {
    var id: String
    var name: String?
    var komp: Int?
}

struct Meldefluss: Decodable {
    var aus: Bool?
    var von: String?
    var bis: String?
    var komponenten: Int?
    var gesehen: Int?
    var fremd: Int?
    var passend: Int?
    var offen: Int?
    var geraete: [FlussGeraet]?
    var ereignisse: [Ereignis]?
}

// MARK: - Gesamtbild

/// Alles, was das Fenster anzeigt. Jeder Teil kann fehlen (noch nicht geholt oder Abruf fehlgeschlagen).
struct Daten {
    var lage: LageView?
    var waechter: Waechter?
    var flaeche: Angriffsflaeche?
    var fluss: Meldefluss?
    var welt: Weltlage?

    var leer: Bool { lage == nil && waechter == nil && flaeche == nil && fluss == nil && welt == nil }

    /// Befunde, die noch nicht bestätigt sind: aktiv ausgenutzte zuerst, dann nach Stufe, dann nach Ausnutzungswahrscheinlichkeit.
    var offeneBefunde: [Befund] {
        (waechter?.befunde ?? []).filter { $0.acked != true }.sorted { a, b in
            if (a.kev == true) != (b.kev == true) { return a.kev == true }
            let sa = Stufe(a.floor), sb = Stufe(b.floor)
            if sa != sb { return sa < sb }
            return (a.epss ?? 0) > (b.epss ?? 0)
        }
    }

    var bestaetigteBefunde: [Befund] { (waechter?.befunde ?? []).filter { $0.acked == true } }

    /// Aktiv ausgenutzte Lücken (CISA KEV), die noch offen sind
    var ausgenutzt: [Befund] { offeneBefunde.filter { $0.kev == true } }

    /// Lesbare Gerätenamen nach Kennung („nas“ → „NAS“), gelesen aus den Rechnern des Betriebs und den Geräten des Meldungsflusses
    var hostNamen: [String: String] {
        var m: [String: String] = [:]
        for g in fluss?.geraete ?? [] { if let n = g.name { m[g.id] = n } }
        for h in lage?.ops?.hosts ?? [] { if let n = h.name { m[h.id] = n } }
        return m
    }
}

enum Dekoder {
    static func lesen<T: Decodable>(_ typ: T.Type, aus daten: Data) throws -> T {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return try d.decode(T.self, from: daten)
    }

    /// Lädt die fünf Dokumente aus einem Ordner (für die Vorschau ohne Netz): view.json, guard.json, exposure.json, fluss.json, weltlage.json.
    static func ausOrdner(_ ordner: URL) -> Daten {
        func datei<T: Decodable>(_ name: String, _ typ: T.Type) -> T? {
            guard let d = try? Data(contentsOf: ordner.appendingPathComponent(name)) else { return nil }
            do { return try lesen(typ, aus: d) } catch { print("Lesefehler \(name): \(error)"); return nil }
        }
        var daten = Daten()
        daten.lage = datei("view.json", LageView.self)
        daten.waechter = datei("guard.json", Waechter.self)
        daten.flaeche = datei("exposure.json", Angriffsflaeche.self)
        daten.fluss = datei("fluss.json", Meldefluss.self)
        if let d = try? Data(contentsOf: ordner.appendingPathComponent("weltlage.json")) {
            daten.welt = try? JSONDecoder().decode(Weltlage.self, from: d)
        }
        return daten
    }
}
