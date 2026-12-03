import SwiftUI

// Animierte Weltkarte des Fensters. Das Web-Lagebild spielt die Orte der letzten Stunde als Wiedergabe ab: alle 340 ms
// läuft ein Ring von einem echten Ort aus (Radius 1 bis 6,5-fach, 1,5 s, ausblendend), in einer festen, gemischten Reihenfolge,
// wobei ein Ort so oft vorkommt wie seine Anzahl (höchstens 4). Genau das zeichnet diese Schicht über die ruhige Karte (kopf.js, welt()).
// Die Karte darunter bleibt unverändert; nur diese leichte Schicht wird bis zu 30 Mal pro Sekunde neu gezeichnet.

private struct PulsZeitKey: EnvironmentKey {
    static let defaultValue: Double? = nil
}

extension EnvironmentValues {
    /// Fester Zeitpunkt für Vorschau-Bilder (Sekunden); sonst läuft die Zeit.
    var pulsZeit: Double? {
        get { self[PulsZeitKey.self] }
        set { self[PulsZeitKey.self] = newValue }
    }
}

struct Pulsschicht: View {
    let lage: Weltlage
    let p: Palette
    let laeuft: Bool
    @Environment(\.pulsZeit) private var festeZeit

    static let abstand = 0.34   // Sekunden zwischen zwei Ringen
    static let dauer = 1.5      // Lebensdauer eines Rings

    /// Reihenfolge der Orte: jeder Ort höchstens viermal, gemischt mit festem Startwert (damit der Ablauf stets gleich aussieht)
    private let folge: [Int]

    init(lage: Weltlage, p: Palette, laeuft: Bool) {
        self.lage = lage
        self.p = p
        self.laeuft = laeuft
        var f: [Int] = []
        for (i, o) in lage.punkte.enumerated() { f.append(contentsOf: Array(repeating: i, count: min(4, o.anzahl))) }
        var zufall: UInt64 = 11
        func naechste() -> Double {
            zufall = zufall &* 6364136223846793005 &+ 1442695040888963407
            return Double(zufall >> 33) / Double(1 << 31)
        }
        if f.count > 1 {
            for i in stride(from: f.count - 1, to: 0, by: -1) {
                let j = Int(naechste() * Double(i + 1)) % (i + 1)
                f.swapAt(i, j)
            }
        }
        folge = f
    }

    var body: some View {
        Group {
            if let t = festeZeit {
                zeichnung(t)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !laeuft)) { kontext in
                    zeichnung(laeuft ? kontext.date.timeIntervalSinceReferenceDate : nil)
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func zeichnung(_ t: Double?) -> some View {
        Canvas { ctx, size in
            guard let t, !folge.isEmpty else { return }
            let s = size.width / Kartenmass.vw
            let n = folge.count
            let aktuell = Int((t / Pulsschicht.abstand).rounded(.down))
            for k in (aktuell - 5)...aktuell {
                let alter = t - Double(k) * Pulsschicht.abstand
                guard alter >= 0, alter < Pulsschicht.dauer else { continue }
                let ort = lage.punkte[folge[((k % n) + n) % n]]
                let e = 1 - pow(1 - alter / Pulsschicht.dauer, 2.2)       // „ease-out“ wie im Web
                let masstab = 1 + 5.5 * e
                let mitte = CGPoint(x: (ort.lon + 180) / 360 * Kartenmass.vw * s,
                                    y: (Kartenmass.top + (Kartenmass.latMax - ort.breite) / Kartenmass.span * Kartenmass.maph) * s)
                let r = 3 * masstab * s
                let ring = Path(ellipseIn: CGRect(x: mitte.x - r, y: mitte.y - r, width: 2 * r, height: 2 * r))
                // etwas kräftiger als im Web (dort 0,9 und 1,3 Einheiten), damit der Ring neben dichten Punkthaufen nicht untergeht
                ctx.stroke(ring, with: .color(p.typFarbe(ort.typ).opacity(1.0 * pow(1 - e, 0.8))),
                           lineWidth: max(1.2, 1.7 * (1 + 1.4 * e) * s))
            }
        }
    }
}
