import SwiftUI
import AppKit

// Rahmen des Fensters: Seitenleiste mit sechs Bereichen, Kopfleiste, Meldung bei Verbindungsproblemen, Hintergrund.

@MainActor
final class Navigation: ObservableObject {
    @Published var bereich: Bereich = .uebersicht

    /// Springt in den Bereich, den eine Adresse `cybersec-lagebild://<bereich>` nennt.
    func oeffne(_ url: URL) {
        if let b = Bereich.aus(url: url) { bereich = b }
    }
}

/// Kleine Anzeige rechts neben dem Namen in der Seitenleiste
enum Marke {
    case keine
    case punkt(Stufe)
    case zahl(String, Stufe)
}

extension Daten {
    func marke(fuer bereich: Bereich) -> Marke {
        switch bereich {
        case .uebersicht:
            return lage?.lage != nil ? .punkt(Stufe(lage?.lage?.stufe)) : .keine
        case .angriffe:
            if let w = welt, w.gesamt > 0 { return .zahl(Zahl.ganz(w.gesamt), .aus) }
            return .keine
        case .schwachstellen:
            guard waechter != nil else { return .keine }
            let n = offeneBefunde.filter { $0.kev == true || Stufe($0.floor) <= .warnung }.count
            if n == 0 { return .punkt(.ok) }
            return .zahl("\(n)", ausgenutzt.isEmpty ? .warnung : .kritisch)
        case .netz:
            guard let lage else { return .keine }
            let n = lage.devices?.unknown?.count ?? lage.net?.unknown ?? 0
            return n > 0 ? .zahl("\(n)", .hinweis) : .punkt(.ok)
        case .systeme:
            guard let ops = lage?.ops else { return .keine }
            let n = ops.nIssues ?? ops.issues?.count ?? 0
            return n > 0 ? .zahl("\(n)", .warnung) : .punkt(.ok)
        case .angriffsflaeche:
            guard let s = flaeche?.summe else { return .keine }
            let n = (s.unklar ?? 0) + (s.fehlt ?? 0) + (s.ohneAnmeldung ?? 0) + (s.abweichungen ?? 0)
            return n > 0 ? .zahl("\(n)", .hinweis) : .punkt(.ok)
        }
    }
}

// MARK: - Hauptfenster

struct Hauptfenster: View {
    @ObservedObject var speicher: Speicher
    @ObservedObject var nav: Navigation
    /// In der Vorschau ohne Scrollen, damit der ganze Bereich auf ein Bild passt.
    var scrollen = true
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        HStack(spacing: 0) {
            Seitenleiste(speicher: speicher, nav: nav)
                .frame(width: 236)
            Rectangle().fill(t.linie).frame(width: 1)
            VStack(spacing: 0) {
                Kopfleiste(speicher: speicher, bereich: nav.bereich)
                if let fehler = speicher.fehler {
                    Meldebalken(text: fehler, letzterErfolg: speicher.letzterErfolg)
                        .padding(.horizontal, 28)
                        .padding(.bottom, 10)
                }
                flaeche
            }
        }
        .background(Hintergrund(stufe: Stufe(speicher.daten.lage?.lage?.stufe)))
        .environmentObject(nav)
        .environment(\.locale, Locale(identifier: "de_DE"))
    }

    @ViewBuilder
    private var flaeche: some View {
        if scrollen {
            ScrollView {
                inhalt.padding(.horizontal, 28).padding(.top, 6).padding(.bottom, 32)
            }
            .id(nav.bereich)
        } else {
            inhalt.padding(.horizontal, 28).padding(.top, 6).padding(.bottom, 32)
        }
    }

    @ViewBuilder
    private var inhalt: some View {
        let d = speicher.daten
        Group {
            if d.leer {
                if speicher.fehler != nil {
                    LeerHinweis(symbol: "wifi.exclamationmark", titel: "Das Lagebild antwortet nicht",
                                text: "Läuft das Lagebild, und ist dieser Mac im selben Netz oder per VPN damit verbunden?")
                } else {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Lagebild wird geholt …").font(.system(size: 13)).foregroundStyle(Thema.fuer(schema).text2)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 80)
                }
            } else {
                switch nav.bereich {
                case .uebersicht: UebersichtAnsicht(daten: d)
                case .angriffe: AngriffeAnsicht(daten: d)
                case .schwachstellen: SchwachstellenAnsicht(daten: d)
                case .netz: NetzAnsicht(daten: d)
                case .systeme: SystemeAnsicht(daten: d)
                case .angriffsflaeche: AngriffsflaecheAnsicht(daten: d)
                }
            }
        }
        .frame(maxWidth: 1080, alignment: .topLeading)
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}

// MARK: - Hintergrund

/// Dunkelblauer Grund mit zwei weichen Lichtflecken; links oben färbt sich das Licht nach der Lage (Warnung gelb, kritisch rot), wie im Web-Lagebild.
struct Hintergrund: View {
    let stufe: Stufe
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        let oben: Color
        switch stufe {
        case .warnung: oben = t.warn.opacity(t.dunkel ? 0.14 : 0.12)
        case .kritisch: oben = t.schlecht.opacity(t.dunkel ? 0.18 : 0.14)
        default: oben = t.glow1
        }
        return ZStack {
            t.hintergrund
            RadialGradient(colors: [oben, .clear], center: .topLeading, startRadius: 0, endRadius: 640)
            RadialGradient(colors: [t.glow2, .clear], center: .topTrailing, startRadius: 0, endRadius: 560)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Seitenleiste

struct Seitenleiste: View {
    @ObservedObject var speicher: Speicher
    @ObservedObject var nav: Navigation
    @Environment(\.colorScheme) private var schema

    private var logo: Image {
        if let bild = NSImage(named: "AppIcon") { return Image(nsImage: bild) }
        return Image(systemName: "shield.lefthalf.filled")
    }

    var body: some View {
        let t = Thema.fuer(schema)
        let verbunden = speicher.fehler == nil && speicher.letzterErfolg != nil
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                logo.resizable().scaledToFit().frame(width: 34, height: 34)
                VStack(alignment: .leading, spacing: 0) {
                    Text("CyberSec-Lagebild").font(.system(size: 14, weight: .semibold)).foregroundStyle(t.text)
                    Text("Lagebild").font(.system(size: 11.5)).foregroundStyle(t.text3)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 40)

            VStack(spacing: 3) {
                ForEach(Bereich.allCases) { b in
                    SeitenZeile(bereich: b, aktiv: nav.bereich == b, marke: speicher.daten.marke(fuer: b)) { nav.bereich = b }
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 24)

            Spacer(minLength: 16)

            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 7) {
                    Punkt(farbe: verbunden ? t.ok : t.warn, groesse: 7)
                    Text(verbunden ? "Verbunden" : (speicher.letzterErfolg == nil ? "Verbinde …" : "Keine Verbindung"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(t.text2)
                }
                if let e = speicher.letzterErfolg {
                    HStack(spacing: 3) {
                        Text("Aktualisiert")
                        VorZeit(datum: e)
                    }
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.text3)
                }
                Button {
                    NSWorkspace.shared.open(Speicher.standardBasis)
                } label: {
                    Label("Im Browser öffnen", systemImage: "arrow.up.right.square")
                        .font(.system(size: 11.5))
                        .foregroundStyle(t.akzent)
                }
                .buttonStyle(.plain)
                .help("Das Lagebild im Browser öffnen")
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 18)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(t.seitenleiste.opacity(t.dunkel ? 0.78 : 0.7))
    }
}

struct SeitenZeile: View {
    let bereich: Bereich
    let aktiv: Bool
    let marke: Marke
    let aktion: () -> Void
    @StateObject private var darueber = Schalter()
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        let form = RoundedRectangle(cornerRadius: 9, style: .continuous)
        Button(action: aktion) {
            HStack(spacing: 10) {
                Image(systemName: bereich.symbol)
                    .font(.system(size: 14, weight: .medium))
                    .frame(width: 20)
                    .foregroundStyle(aktiv ? t.akzent : t.text2)
                Text(bereich.titel)
                    .font(.system(size: 13.5, weight: aktiv ? .semibold : .medium))
                    .foregroundStyle(aktiv ? t.text : t.text2)
                Spacer(minLength: 4)
                markenAnsicht(t)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(form.fill(aktiv ? t.akzent.opacity(0.16) : (darueber.an ? t.flaeche2 : Color.clear)))
            .contentShape(form)
        }
        .buttonStyle(.plain)
        .onHover { darueber.an = $0 }
        .accessibilityLabel(bereich.titel)
    }

    @ViewBuilder
    private func markenAnsicht(_ t: Thema) -> some View {
        switch marke {
        case .keine: EmptyView()
        case .punkt(let s): Punkt(farbe: t.farbe(s), groesse: 7)
        case .zahl(let z, let s):
            Text(z)
                .font(.system(size: 11.5, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(s == .aus ? t.text3 : t.farbe(s))
                .padding(.horizontal, 7)
                .padding(.vertical, 1.5)
                .background(Capsule().fill((s == .aus ? t.text3 : t.farbe(s)).opacity(0.15)))
        }
    }
}

// MARK: - Kopfleiste und Meldung

struct Kopfleiste: View {
    @ObservedObject var speicher: Speicher
    let bereich: Bereich
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(bereich.titel)
                    .font(.system(size: 24, weight: .semibold))
                    .tracking(-0.4)
                    .foregroundStyle(t.text)
                Text(bereich.untertitel)
                    .font(.system(size: 13))
                    .foregroundStyle(t.text2)
            }
            Spacer(minLength: 12)
            Button {
                Task { await speicher.aktualisieren() }
            } label: {
                HStack(spacing: 6) {
                    if speicher.laeuft {
                        ProgressView().controlSize(.small)
                    } else {
                        Image(systemName: "arrow.clockwise").font(.system(size: 12, weight: .semibold))
                    }
                    Text("Aktualisieren").font(.system(size: 12.5, weight: .medium))
                }
                .foregroundStyle(t.text2)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(Capsule().fill(t.flaeche))
                .overlay(Capsule().strokeBorder(t.linie, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .help("Daten jetzt neu holen (⌘R)")
        }
        .padding(.horizontal, 28)
        .padding(.top, 26)
        .padding(.bottom, 14)
    }
}

struct Meldebalken: View {
    @Environment(\.colorScheme) private var schema
    let text: String
    let letzterErfolg: Date?

    var body: some View {
        let t = Thema.fuer(schema)
        HStack(spacing: 8) {
            Image(systemName: "wifi.exclamationmark").foregroundStyle(t.warn)
            Text(text).foregroundStyle(t.text)
            if let e = letzterErfolg {
                HStack(spacing: 3) {
                    Text("· Stand")
                    VorZeit(datum: e)
                }
                .foregroundStyle(t.text2)
            }
            Spacer(minLength: 0)
        }
        .font(.system(size: 12.5, weight: .medium))
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(t.warn.opacity(0.12)))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(t.warn.opacity(0.4), lineWidth: 1))
    }
}
