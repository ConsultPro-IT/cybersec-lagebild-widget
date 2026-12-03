import SwiftUI

// Wiederverwendbare Bausteine des Fensters: Karte, Chip, Kennzahl, Balken, Ring, Verlaufslinie, Abschnittskopf, Zeitangaben.

/// Ein Ein/Aus-Zustand für eine einzelne Ansicht (Aufklappen, Hover). Die Command Line Tools haben das SwiftUI-Makro-Plugin
/// für `@State` nicht, deshalb hier ein kleines Beobachtungsobjekt mit `@StateObject`.
final class Schalter: ObservableObject {
    @Published var an: Bool
    init(_ anfang: Bool = false) { an = anfang }
}

// MARK: - Karte

struct Karte<Inhalt: View>: View {
    @Environment(\.colorScheme) private var schema
    let innen: CGFloat
    let toenung: Color?
    let gleichHoch: Bool
    let inhalt: Inhalt

    /// `gleichHoch`: in einem Raster auf die Höhe der höchsten Karte der Zeile strecken
    init(innen: CGFloat = 16, toenung: Color? = nil, gleichHoch: Bool = false, @ViewBuilder inhalt: () -> Inhalt) {
        self.innen = innen
        self.toenung = toenung
        self.gleichHoch = gleichHoch
        self.inhalt = inhalt()
    }

    var body: some View {
        let t = Thema.fuer(schema)
        let form = RoundedRectangle(cornerRadius: 14, style: .continuous)
        inhalt
            .padding(innen)
            .frame(maxWidth: .infinity, maxHeight: gleichHoch ? .infinity : nil, alignment: .topLeading)
            .background(form.fill(t.flaeche))
            .background(form.fill((toenung ?? .clear).opacity(0.07)))
            .overlay(form.strokeBorder(toenung?.opacity(0.38) ?? t.linie, lineWidth: 1))
            .shadow(color: t.schatten, radius: 14, y: 8)
    }
}

// MARK: - Chip und Punkt

struct Chip: View {
    let text: String
    let farbe: Color
    var symbol: String? = nil

    var body: some View {
        HStack(spacing: 4) {
            if let symbol { Image(systemName: symbol).font(.system(size: 10, weight: .semibold)) }
            Text(text).lineLimit(1)
        }
        .font(.system(size: 11.5, weight: .medium))
        .foregroundStyle(farbe)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(Capsule().fill(farbe.opacity(0.15)))
    }
}

struct Punkt: View {
    let farbe: Color
    var groesse: CGFloat = 8

    var body: some View {
        Circle()
            .fill(farbe)
            .frame(width: groesse, height: groesse)
            .shadow(color: farbe.opacity(0.55), radius: 3)
    }
}

// MARK: - Kennzahl

struct Kennzahl: View {
    @Environment(\.colorScheme) private var schema
    let wert: String
    let titel: String
    let farbe: Color
    var unter: String? = nil

    var body: some View {
        let t = Thema.fuer(schema)
        VStack(alignment: .leading, spacing: 3) {
            Text(wert)
                .font(.system(size: 30, weight: .semibold))
                .monospacedDigit()
                .tracking(-0.8)
                .foregroundStyle(farbe)
            Text(titel)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(t.text2)
            if let unter {
                Text(unter).font(.system(size: 11.5)).foregroundStyle(t.text3)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Balken, Segmente, Ring, Verlauf

struct Balken: View {
    @Environment(\.colorScheme) private var schema
    let anteil: Double
    let farbe: Color
    var hoehe: CGFloat = 6

    var body: some View {
        let t = Thema.fuer(schema)
        Capsule()
            .fill(t.linie)
            .frame(height: hoehe)
            .overlay(alignment: .leading) {
                GeometryReader { g in
                    Capsule().fill(farbe).frame(width: max(hoehe, g.size.width * min(1, max(0, anteil))))
                }
            }
    }
}

struct Segmentleiste: View {
    let segmente: [(wert: Double, farbe: Color)]
    var hoehe: CGFloat = 8

    var body: some View {
        GeometryReader { g in
            let aktiv = segmente.filter { $0.wert > 0 }
            let summe = max(1, aktiv.reduce(0) { $0 + $1.wert })
            let luecke: CGFloat = 3
            let nutz = max(0, g.size.width - luecke * CGFloat(max(0, aktiv.count - 1)))
            HStack(spacing: luecke) {
                ForEach(Array(aktiv.enumerated()), id: \.offset) { _, s in
                    Capsule().fill(s.farbe).frame(width: max(4, nutz * s.wert / summe))
                }
            }
        }
        .frame(height: hoehe)
    }
}

struct Ring: View {
    @Environment(\.colorScheme) private var schema
    let anteil: Double
    let farbe: Color
    var linie: CGFloat = 9

    var body: some View {
        let t = Thema.fuer(schema)
        ZStack {
            Circle().stroke(t.linie, lineWidth: linie)
            Circle()
                .trim(from: 0, to: min(1, max(0.001, anteil)))
                .stroke(farbe, style: StrokeStyle(lineWidth: linie, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
}

/// Verlaufslinie mit zarter Fläche darunter
struct Verlauf: View {
    let werte: [Double]
    let farbe: Color
    var mitFlaeche = true
    var untergrenze: Double? = nil
    var obergrenze: Double? = nil

    var body: some View {
        Canvas { ctx, size in
            guard werte.count > 1 else { return }
            let lo = untergrenze ?? (werte.min() ?? 0)
            let hi = max(obergrenze ?? (werte.max() ?? 1), lo + 0.0001)
            let n = Double(werte.count - 1)
            var punkte: [CGPoint] = []
            for (i, w) in werte.enumerated() {
                let anteil = (min(max(w, lo), hi) - lo) / (hi - lo)
                punkte.append(CGPoint(x: size.width * Double(i) / n, y: size.height - 2 - anteil * (size.height - 4)))
            }
            var linie = Path()
            linie.addLines(punkte)
            if mitFlaeche {
                var flaeche = linie
                flaeche.addLine(to: CGPoint(x: size.width, y: size.height))
                flaeche.addLine(to: CGPoint(x: 0, y: size.height))
                flaeche.closeSubpath()
                ctx.fill(flaeche, with: .linearGradient(Gradient(colors: [farbe.opacity(0.28), farbe.opacity(0)]),
                                                        startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
            }
            ctx.stroke(linie, with: .color(farbe), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
        }
    }
}

// MARK: - Überschriften, Hinweise

struct Abschnitt: View {
    @Environment(\.colorScheme) private var schema
    let titel: String
    var zusatz: String? = nil

    var body: some View {
        let t = Thema.fuer(schema)
        HStack(alignment: .firstTextBaseline) {
            Text(titel.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .tracking(1.1)
                .foregroundStyle(t.text3)
            Spacer(minLength: 8)
            if let zusatz {
                Text(zusatz).font(.system(size: 12)).foregroundStyle(t.text3)
            }
        }
        .padding(.horizontal, 2)
    }
}

struct LeerHinweis: View {
    @Environment(\.colorScheme) private var schema
    let symbol: String
    let titel: String
    let text: String

    var body: some View {
        let t = Thema.fuer(schema)
        VStack(spacing: 8) {
            Image(systemName: symbol).font(.system(size: 30, weight: .light)).foregroundStyle(t.text3)
            Text(titel).font(.system(size: 16, weight: .semibold)).foregroundStyle(t.text)
            Text(text).font(.system(size: 13)).foregroundStyle(t.text2).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}

/// Trennlinie innerhalb einer Karte
struct Trenner: View {
    @Environment(\.colorScheme) private var schema
    var body: some View { Rectangle().fill(Thema.fuer(schema).linie).frame(height: 1) }
}

// MARK: - Zeit und Zahlen

enum Zeit {
    /// „gerade eben“, „vor 9 Min.“, „vor 3 Std.“, „vor 2 Tagen“
    static func vor(_ datum: Date, jetzt: Date = Date()) -> String {
        vorSekunden(max(0, jetzt.timeIntervalSince(datum)))
    }

    static func vorSekunden(_ s: Double) -> String {
        if s < 20 { return "gerade eben" }
        if s < 90 { return "vor \(Int(s.rounded())) s" }
        if s < 3600 { return "vor \(Int((s / 60).rounded())) Min." }
        if s < 86400 { return "vor \(Int((s / 3600).rounded())) Std." }
        let tage = Int((s / 86400).rounded())
        return tage == 1 ? "vor 1 Tag" : "vor \(tage) Tagen"
    }

    /// „seit 4 Tagen“, „seit 3 Std.“ (vom Unix-Zeitpunkt bis jetzt)
    static func seit(_ unix: Double, jetzt: Date = Date()) -> String {
        let s = max(0, jetzt.timeIntervalSince(Date(timeIntervalSince1970: unix)))
        if s < 3600 { return "seit \(max(1, Int((s / 60).rounded()))) Min." }
        if s < 86400 { return "seit \(Int((s / 3600).rounded())) Std." }
        let tage = Int((s / 86400).rounded())
        return tage == 1 ? "seit 1 Tag" : "seit \(tage) Tagen"
    }

    static func dauer(_ s: Double) -> String {
        if s < 90 { return "\(Int(s.rounded())) s" }
        if s < 5400 { return "\(Int((s / 60).rounded())) Min." }
        return "\(Int((s / 3600).rounded())) Std."
    }

    private static let kurzFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "de_DE")
        f.dateFormat = "dd.MM. HH:mm"
        return f
    }()

    private static let tagFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "de_DE")
        f.dateFormat = "dd.MM.yyyy"
        return f
    }()

    private static let uhrFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "de_DE")
        f.dateFormat = "HH:mm"
        return f
    }()

    static func kurz(_ unix: Double) -> String { kurzFormat.string(from: Date(timeIntervalSince1970: unix)) }
    static func tag(_ unix: Double) -> String { tagFormat.string(from: Date(timeIntervalSince1970: unix)) }
    static func uhr(_ datum: Date) -> String { uhrFormat.string(from: datum) }
}

/// Aktualisiert sich selbst („vor 9 Min.“ wird nach und nach „vor 10 Min.“)
struct VorZeit: View {
    let datum: Date

    var body: some View {
        TimelineView(.periodic(from: .now, by: 15)) { kontext in
            Text(Zeit.vor(datum, jetzt: kontext.date))
        }
    }
}

enum Zahl {
    private static let ganzFormat: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "de_DE")
        f.numberStyle = .decimal
        f.maximumFractionDigits = 0
        return f
    }()

    /// Ganze Zahl mit Tausenderpunkt: 1.131
    static func ganz(_ n: Int) -> String { ganzFormat.string(from: NSNumber(value: n)) ?? "\(n)" }

    /// Dezimalzahl mit Komma: 3,8
    static func dez(_ x: Double, _ stellen: Int = 1) -> String {
        String(format: "%.\(stellen)f", x).replacingOccurrences(of: ".", with: ",")
    }

    /// Anteil 0…1 als Prozent mit Komma: 99,9 %
    static func prozent(_ anteil: Double, _ stellen: Int = 1) -> String { dez(anteil * 100, stellen) + " %" }

    /// Flaggen-Emoji aus dem Ländercode („DE“ → 🇩🇪)
    static func flagge(_ code: String) -> String {
        let basis: UInt32 = 127397
        var s = ""
        for u in code.uppercased().unicodeScalars where u.value >= 65 && u.value <= 90 {
            if let z = UnicodeScalar(basis + u.value) { s.unicodeScalars.append(z) }
        }
        return s.count == 1 ? s : "🌐"
    }
}
