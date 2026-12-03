import Foundation

// Datenmodell von GET /api/weltlage des Lagebilds.
// Die Karte im Lagebild („Welt“ in kopf.js) zeichnet genau diese Felder.

struct Angriffstyp: Decodable {
    let id: String
    let name: String
    let n: Int
}

/// ["CN", "China", 14] → Land mit Anteil in Prozent
struct Herkunft: Decodable {
    let code: String
    let name: String
    let prozent: Int

    init(code: String, name: String, prozent: Int) {
        self.code = code; self.name = name; self.prozent = prozent
    }

    init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer()
        code = try c.decode(String.self)
        name = try c.decode(String.self)
        prozent = Int(try c.decode(Double.self).rounded())
    }
}

/// [Länge, Breite, Typindex, Anzahl] → ein Rasterpunkt der Karte (0,5-Grad-Raster)
struct Ortspunkt: Decodable {
    let lon: Double
    let breite: Double
    let typ: Int
    let anzahl: Int

    init(lon: Double, breite: Double, typ: Int, anzahl: Int) {
        self.lon = lon; self.breite = breite; self.typ = typ; self.anzahl = anzahl
    }

    init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer()
        lon = try c.decode(Double.self)
        breite = try c.decode(Double.self)
        typ = Int(try c.decode(Double.self))
        anzahl = Int(try c.decode(Double.self))
    }
}

struct Weltlage: Decodable {
    let aus: Bool
    let leer: Bool
    let stand: Double            // Unix-Zeit der letzten Berechnung im Lagebild
    let fehler: String?
    let gesamt: Int
    let typen: [Angriffstyp]
    let laender: [Herkunft]
    let punkte: [Ortspunkt]
    let heimat: [Double]         // [Länge, Breite] des Heimnetzes

    enum CodingKeys: String, CodingKey {
        case aus, leer, stand, fehler, gesamt, typen, laender, punkte, heimat
    }

    init(aus: Bool = false, leer: Bool = false, stand: Double, fehler: String? = nil, gesamt: Int,
         typen: [Angriffstyp], laender: [Herkunft], punkte: [Ortspunkt], heimat: [Double]) {
        self.aus = aus; self.leer = leer; self.stand = stand; self.fehler = fehler; self.gesamt = gesamt
        self.typen = typen; self.laender = laender; self.punkte = punkte; self.heimat = heimat
    }

    // Tolerant: fehlt ein Feld (z. B. wenn die Karte im Lagebild aus ist), gibt es einen leeren Standardwert.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        aus = try c.decodeIfPresent(Bool.self, forKey: .aus) ?? false
        leer = try c.decodeIfPresent(Bool.self, forKey: .leer) ?? false
        stand = try c.decodeIfPresent(Double.self, forKey: .stand) ?? 0
        fehler = try c.decodeIfPresent(String.self, forKey: .fehler)
        gesamt = try c.decodeIfPresent(Int.self, forKey: .gesamt) ?? 0
        typen = try c.decodeIfPresent([Angriffstyp].self, forKey: .typen) ?? []
        laender = try c.decodeIfPresent([Herkunft].self, forKey: .laender) ?? []
        punkte = try c.decodeIfPresent([Ortspunkt].self, forKey: .punkte) ?? []
        heimat = try c.decodeIfPresent([Double].self, forKey: .heimat) ?? []
    }

    /// Erfundene Beispieldaten für Galerie-Vorschau und Platzhalter (keine echten Meldungen).
    static let beispiel = Weltlage(
        stand: Date().timeIntervalSince1970,
        gesamt: 640,
        typen: [Angriffstyp(id: "mail", name: "Mail", n: 260), Angriffstyp(id: "ssh", name: "SSH", n: 230),
                Angriffstyp(id: "bots", name: "Bots", n: 80), Angriffstyp(id: "web", name: "Web", n: 40),
                Angriffstyp(id: "andere", name: "Sonstige", n: 30)],
        laender: [Herkunft(code: "CN", name: "China", prozent: 18), Herkunft(code: "US", name: "USA", prozent: 12),
                  Herkunft(code: "IN", name: "Indien", prozent: 8), Herkunft(code: "BR", name: "Brasilien", prozent: 6),
                  Herkunft(code: "RU", name: "Russland", prozent: 5)],
        punkte: [
            Ortspunkt(lon: 116, breite: 40, typ: 3, anzahl: 6), Ortspunkt(lon: 121, breite: 31, typ: 0, anzahl: 5),
            Ortspunkt(lon: 78, breite: 20, typ: 3, anzahl: 4), Ortspunkt(lon: -77, breite: 39, typ: 0, anzahl: 4),
            Ortspunkt(lon: -122, breite: 37, typ: 3, anzahl: 3), Ortspunkt(lon: -46, breite: -23, typ: 4, anzahl: 3),
            Ortspunkt(lon: 37, breite: 55, typ: 0, anzahl: 3), Ortspunkt(lon: 2, breite: 48, typ: 1, anzahl: 2),
            Ortspunkt(lon: 30, breite: -26, typ: 5, anzahl: 1), Ortspunkt(lon: 151, breite: -33, typ: 3, anzahl: 1),
            Ortspunkt(lon: 100, breite: 14, typ: 0, anzahl: 2), Ortspunkt(lon: 28, breite: 41, typ: 4, anzahl: 2),
        ],
        heimat: [10.0, 51.2])
}

/// Index der Farbe je Angriffsart (wie IDX in kopf.js)
func typIndex(_ id: String) -> Int {
    switch id {
    case "ssh": return 0
    case "web": return 1
    case "sip": return 2
    case "mail": return 3
    case "bots": return 4
    default: return 5
    }
}
