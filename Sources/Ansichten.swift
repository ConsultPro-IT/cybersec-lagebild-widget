import SwiftUI

// Ansichten des Widgets. Absichtlich ohne WidgetKit, damit die Kommandozeilen-Vorschau (Vorschau/Vorschau.swift)
// dieselben Views zeichnet wie das Widget.

enum Groesse { case mittel, gross, extraGross }

/// Maße der Karte, wie in kopf.js des Lagebilds (Fläche 600 × 300, Gleichwinkelprojektion, Breite 82 bis -56).
enum Kartenmass {
    static let vw = 600.0
    static let latMax = 82.0
    static let latMin = -56.0
    static let span = latMax - latMin
    static let top = 6.0
    static let maph = vw * span / 360.0
}

enum BandArt { case voll, kompakt, nurZahl }

extension LandRaster {
    /// Alle Landpunkte als (Spalte, Zeile), einmal aus den Textzeilen gelesen.
    static let zellen: [(Int, Int)] = {
        var out: [(Int, Int)] = []
        for (j, zeile) in zeilen.enumerated() {
            for (i, c) in zeile.enumerated() where c == "1" { out.append((i, j)) }
        }
        return out
    }()
}

// MARK: - Karte

/// Die punktierte Weltkarte mit den Angreifer-Punkten, gezeichnet auf einer Fläche im Seitenverhältnis 2:1.
struct KartenCanvas: View {
    let lage: Weltlage
    let p: Palette
    var punktSkala = 1.0          // Faktor für Angreifer-Punkte (App-Icon zeichnet größer)
    var landSkala = 1.0           // Faktor für die Landpunkte
    var landDeckkraft = 0.4       // Deckkraft der Landpunkte (App-Icon zeichnet kräftiger)
    var beschriftung = true       // „HEIMNETZ“ neben dem Marker

    var body: some View {
        Canvas { ctx, size in
            let s = size.width / Kartenmass.vw
            // Auf kleinen Flächen (Mittel-Widget) Punkte etwas größer zeichnen, sonst verschwinden sie.
            let boost = max(1.0, 0.8 / s) * punktSkala

            func pt(_ lon: Double, _ lat: Double) -> CGPoint {
                CGPoint(x: (lon + 180) / 360 * Kartenmass.vw * s,
                        y: (Kartenmass.top + (Kartenmass.latMax - lat) / Kartenmass.span * Kartenmass.maph) * s)
            }
            func kreis(_ c: CGPoint, _ r: Double) -> Path {
                Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
            }

            // Land als Punktraster
            var land = Path()
            let lr = 1.05 * s * min(max(1.0, 0.8 / s), 1.5) * landSkala
            for (i, j) in LandRaster.zellen {
                let x = (LandRaster.schritt / 2 + Double(i) * LandRaster.schritt) * s
                let y = (Kartenmass.top + LandRaster.schritt / 2 + Double(j) * LandRaster.schritt) * s
                land.addEllipse(in: CGRect(x: x - lr, y: y - lr, width: 2 * lr, height: 2 * lr))
            }
            ctx.fill(land, with: .color(p.land.opacity(landDeckkraft)))

            // Angreifer: weicher Hof, dann Kern
            for o in lage.punkte {
                let q = pt(o.lon, o.breite)
                let rad = (1.5 + Double(o.anzahl).squareRoot() * 0.85) * s * boost
                let f = p.typFarbe(o.typ)
                ctx.fill(kreis(q, rad * 2.6), with: .color(f.opacity(0.14)))
                ctx.fill(kreis(q, rad), with: .color(f.opacity(0.9)))
            }

            // Heimnetz
            if lage.heimat.count == 2 {
                let h = pt(lage.heimat[0], lage.heimat[1])
                ctx.stroke(kreis(h, 5.5 * s * boost), with: .color(p.text.opacity(0.85)), lineWidth: 1.2 * s * boost)
                ctx.fill(kreis(h, 2 * s * boost), with: .color(p.text))
                if s > 0.8 && beschriftung {
                    ctx.draw(Text("HEIMNETZ").font(.system(size: 7.5 * s, weight: .semibold, design: .monospaced)).tracking(1)
                                .foregroundStyle(p.text),
                             at: CGPoint(x: h.x + 9 * s, y: h.y + 6 * s), anchor: .leading)
                }
            }
        }
    }
}

// MARK: - Band (Zahl, Arten, Herkunft)

struct Band: View {
    let lage: Weltlage
    let p: Palette
    let art: BandArt
    let breite: CGFloat

    private var k: CGFloat { breite / 600 }
    private var zahlGroesse: CGFloat { art == .voll ? max(24, min(40, 30 * k)) : 22 }
    private var kleinGroesse: CGFloat { art == .voll ? max(9, min(13, 11 * k)) : 8 }
    private var legendeGroesse: CGFloat { art == .voll ? max(10, min(14, 12 * k)) : 8.5 }
    private var typenSortiert: [Angriffstyp] { lage.typen.sorted { $0.n > $1.n } }

    var body: some View {
        // ViewThatFits wählt die erste Fassung, die in die Breite passt (wie die Container-Abfrage im Lagebild,
        // die bei schmaler Fläche „Meiste Adressen aus“ ausblendet). Ohne das würde das Band die Karte aufweiten.
        ViewThatFits(in: .horizontal) {
            if art == .voll {
                HStack(alignment: .center, spacing: 18) {
                    zahlBlock
                    legende(typenSortiert, spacing: 10)
                    Spacer(minLength: 0)
                    herkunft
                }
                HStack(alignment: .center, spacing: 18) {
                    zahlBlock
                    legende(typenSortiert, spacing: 10)
                    Spacer(minLength: 0)
                }
            } else if art == .kompakt {
                HStack(alignment: .center, spacing: 8) {
                    zahlBlock
                    VStack(alignment: .leading, spacing: 1) {
                        legende(Array(typenSortiert.prefix(3)), spacing: 6)
                        legende(Array(typenSortiert.dropFirst(3)), spacing: 6)
                    }
                    Spacer(minLength: 0)
                }
            } else {
                HStack(alignment: .center, spacing: 8) {
                    zahlBlock
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(.horizontal, 4)
        .clipped()
    }

    /// Name in Grau, Wert fett daneben (ohne das veraltete Text + Text).
    private func paar(_ name: String, _ wert: String) -> some View {
        HStack(spacing: 3) {
            Text(name).foregroundStyle(p.text2)
            Text(wert).bold().foregroundStyle(p.text)
        }
        .font(.system(size: legendeGroesse))
    }

    private var zahlBlock: some View {
        HStack(spacing: 6) {
            Text("\(lage.gesamt)")
                .font(.system(size: zahlGroesse, weight: .semibold))
                .monospacedDigit()
                .tracking(-0.8)
                .foregroundStyle(p.text)
            VStack(alignment: .leading, spacing: 0) {
                Text(art == .voll ? "Angreifer-Adressen" : "Adressen")
                Text(art == .voll ? "in der letzten Stunde" : "letzte Stunde")
            }
            .font(.system(size: kleinGroesse))
            .foregroundStyle(p.text3)
        }
        .fixedSize()
    }

    private func legende(_ arten: [Angriffstyp], spacing: CGFloat) -> some View {
        HStack(spacing: spacing) {
            ForEach(Array(arten.enumerated()), id: \.offset) { _, t in
                HStack(spacing: 3) {
                    Circle().fill(p.typFarbe(typIndex(t.id))).frame(width: legendeGroesse * 0.75, height: legendeGroesse * 0.75)
                    paar(t.name, "\(t.n)")
                }
            }
        }
        .fixedSize()
    }

    private var herkunft: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("Meiste Adressen aus").font(.system(size: kleinGroesse)).foregroundStyle(p.text3)
            HStack(spacing: 8) {
                ForEach(Array(lage.laender.prefix(3).enumerated()), id: \.offset) { _, l in
                    paar(l.name, "\(l.prozent) %")
                }
            }
        }
        .fixedSize()
    }
}

/// Karte plus Band im Seitenverhältnis 2:1, wie der Reiter „Welt“ im Lagebild.
struct Stage: View {
    let lage: Weltlage
    let p: Palette
    let band: BandArt

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                KartenCanvas(lage: lage, p: p)
                Band(lage: lage, p: p, art: band, breite: geo.size.width)
                    .frame(width: geo.size.width, height: geo.size.height * 0.22)
            }
            .frame(width: geo.size.width, height: geo.size.height)   // feste Größe: nichts darin darf die Karte aufweiten
        }
        .aspectRatio(2, contentMode: .fit)
    }
}

// MARK: - Auswertung (nur Large) und Fußzeile

struct Auswertung: View {
    let lage: Weltlage
    let p: Palette

    private var arten: [Angriffstyp] { lage.typen.sorted { $0.n > $1.n } }

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                kopf("ANGRIFFSART")
                let maxN = max(1, arten.map(\.n).max() ?? 1)
                ForEach(Array(arten.enumerated()), id: \.offset) { _, t in
                    zeile(farbe: p.typFarbe(typIndex(t.id)), name: t.name, wert: "\(t.n)", anteil: Double(t.n) / Double(maxN))
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                kopf("HERKUNFT")
                let maxP = max(1, lage.laender.map(\.prozent).max() ?? 1)
                ForEach(Array(lage.laender.prefix(5).enumerated()), id: \.offset) { _, l in
                    zeile(farbe: p.text2, name: l.name, wert: "\(l.prozent) %", anteil: Double(l.prozent) / Double(maxP))
                }
            }
        }
        .padding(.horizontal, 4)
    }

    private func kopf(_ text: String) -> some View {
        Text(text).font(.system(size: 8, weight: .semibold, design: .monospaced)).tracking(1).foregroundStyle(p.text3)
    }

    private func zeile(farbe: Color, name: String, wert: String, anteil: Double) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 4) {
                Circle().fill(farbe).frame(width: 6, height: 6)
                Text(name).foregroundStyle(p.text2)
                Spacer(minLength: 2)
                Text(wert).bold().foregroundStyle(p.text).monospacedDigit()
            }
            .font(.system(size: 11))
            GeometryReader { g in
                Capsule().fill(farbe.opacity(0.55)).frame(width: max(2, g.size.width * anteil))
            }
            .frame(height: 2)
        }
    }
}

struct Fuss: View {
    let lage: Weltlage
    let p: Palette
    let offline: Bool
    var kurz = false

    private var zeit: String { Date(timeIntervalSince1970: lage.stand).formatted(date: .omitted, time: .shortened) }

    var body: some View {
        HStack(spacing: 0) {
            if offline { Text("Lagebild nicht erreichbar · ").foregroundStyle(p.warn) }
            Text(kurz ? "Stand \(zeit) · blocklist.de · DB-IP.com"
                      : "blocklist.de, freiwillige Melder · Ort ungefähr, DB-IP.com (CC BY 4.0) · Stand \(zeit) Uhr")
        }
        .font(.system(size: kurz ? 6.5 : 7.5))
        .foregroundStyle(p.text3)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
}

// MARK: - Gesamtansicht

struct LageAnsicht: View {
    let lage: Weltlage?
    let offline: Bool
    let groesse: Groesse
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let p = Palette.fuer(schema)
        if let lage, !lage.aus, !lage.leer, lage.gesamt > 0 {
            inhalt(lage, p)
        } else {
            hinweis(p)
        }
    }

    @ViewBuilder
    private func inhalt(_ lage: Weltlage, _ p: Palette) -> some View {
        switch groesse {
        case .mittel:
            Stage(lage: lage, p: p, band: .kompakt)
                .overlay(alignment: .topLeading) { Fuss(lage: lage, p: p, offline: offline, kurz: true).padding(.leading, 4).padding(.top, 1) }
                .padding(6)
        case .gross:
            VStack(spacing: 8) {
                Stage(lage: lage, p: p, band: .nurZahl)
                Auswertung(lage: lage, p: p)
                Spacer(minLength: 0)
                Fuss(lage: lage, p: p, offline: offline)
            }
            .padding(10)
        case .extraGross:
            VStack(spacing: 4) {
                Stage(lage: lage, p: p, band: .voll)
                Fuss(lage: lage, p: p, offline: offline)
            }
            .padding(8)
        }
    }

    private func hinweis(_ p: Palette) -> some View {
        let text: String
        let unter: String
        if let lage, lage.aus {
            text = "Weltkarte im Lagebild aus"; unter = "Der Lagebild-Kern liefert sie gerade nicht."
        } else if let lage, lage.leer || lage.gesamt == 0 {
            text = "Noch keine Angreifer-Daten"; unter = "Das Lagebild hat noch nichts berechnet."
        } else {
            text = "Lagebild nicht erreichbar"; unter = "Kein Zugriff aufs Heimnetz? Dann zeigt das Widget keinen Stand."
        }
        return VStack(spacing: 4) {
            Text(text).font(.system(size: 13, weight: .semibold)).foregroundStyle(p.text)
            Text(unter).font(.system(size: 10)).foregroundStyle(p.text3).multilineTextAlignment(.center)
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
