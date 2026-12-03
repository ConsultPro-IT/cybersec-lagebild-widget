import SwiftUI

// Bereich „Angriffe“: die große Weltkarte der Angreifer-Adressen der letzten Stunde, Angriffsarten und Herkunft.
// Gleiche Daten und Farben wie der Reiter „Welt“ im Lagebild und das Widget.

struct AngriffeAnsicht: View {
    let daten: Daten
    @Environment(\.colorScheme) private var schema
    @Environment(\.accessibilityReduceMotion) private var bewegungReduziert
    @StateObject private var angehalten = Schalter()

    var body: some View {
        if let w = daten.welt, !w.aus, !w.leer, w.gesamt > 0 {
            inhalt(w)
        } else {
            hinweis
        }
    }

    // MARK: Inhalt

    private func inhalt(_ w: Weltlage) -> some View {
        let t = Thema.fuer(schema)
        return VStack(alignment: .leading, spacing: 22) {
            kopf(w, t)
            kartenKarte(w)
            HStack(alignment: .top, spacing: 14) {
                artKarte(w, t)
                herkunftKarte(w, t)
            }
            Text("Quelle: blocklist.de, Meldungen freiwilliger Server (überwiegend Europa). Der Ort ist nach der IP-Adresse geschätzt und ungefähr (DB-IP.com, CC BY 4.0).")
                .font(.system(size: 11.5))
                .foregroundStyle(t.text3)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func kopf(_ w: Weltlage, _ t: Thema) -> some View {
        let p = Palette.fuer(schema)
        let arten = w.typen.sorted { $0.n > $1.n }
        return HStack(alignment: .bottom, spacing: 24) {
            VStack(alignment: .leading, spacing: 0) {
                Text(Zahl.ganz(w.gesamt))
                    .font(.system(size: 52, weight: .semibold))
                    .monospacedDigit()
                    .tracking(-2)
                    .foregroundStyle(t.text)
                Text("Angreifer-Adressen in der letzten Stunde")
                    .font(.system(size: 13.5))
                    .foregroundStyle(t.text2)
            }
            Spacer(minLength: 12)
            VStack(alignment: .trailing, spacing: 9) {
                HStack(spacing: 14) {
                    ForEach(Array(arten.enumerated()), id: \.offset) { _, a in
                        HStack(spacing: 5) {
                            Circle().fill(p.typFarbe(typIndex(a.id))).frame(width: 8, height: 8)
                            Text(a.name).foregroundStyle(t.text2)
                            Text("\(a.n)").fontWeight(.semibold).monospacedDigit().foregroundStyle(t.text)
                        }
                        .font(.system(size: 12.5))
                    }
                }
                if w.stand > 0 {
                    HStack(spacing: 3) {
                        Text("Berechnet")
                        VorZeit(datum: Date(timeIntervalSince1970: w.stand))
                    }
                    .font(.system(size: 12))
                    .foregroundStyle(t.text3)
                }
            }
        }
    }

    private func kartenKarte(_ w: Weltlage) -> some View {
        let p = Palette.fuer(schema)
        let t = Thema.fuer(schema)
        let verhaeltnis = Kartenmass.vw / (Kartenmass.top + Kartenmass.maph + 6)
        let spielt = !angehalten.an && !bewegungReduziert
        return Karte(innen: 14) {
            ZStack {
                KartenCanvas(lage: w, p: p, landSkala: 1.1, landDeckkraft: 0.46)
                Pulsschicht(lage: w, p: p, laeuft: spielt)
            }
            .aspectRatio(verhaeltnis, contentMode: .fit)
            .overlay(alignment: .topLeading) {
                HStack(spacing: 7) {
                    Image(systemName: spielt ? "dot.radiowaves.left.and.right" : "pause.circle")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(spielt ? t.akzent2 : t.text3)
                    Text(spielt ? "Wiedergabe der letzten Stunde" : "Angehalten")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(t.text2)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(t.flaeche2))
                .padding(4)
                .help("Jeder Ring läuft von einem Ort aus, von dem in der letzten Stunde Angreifer-Adressen kamen. Eine Wiedergabe, keine Echtzeit.")
            }
            .overlay(alignment: .topTrailing) {
                if !bewegungReduziert {
                    Button {
                        angehalten.an.toggle()
                    } label: {
                        Image(systemName: angehalten.an ? "play.fill" : "pause.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(t.text2)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(t.flaeche2))
                    }
                    .buttonStyle(.plain)
                    .padding(4)
                    .help(angehalten.an ? "Wiedergabe fortsetzen" : "Wiedergabe anhalten")
                }
            }
        }
    }

    private func artKarte(_ w: Weltlage, _ t: Thema) -> some View {
        let p = Palette.fuer(schema)
        let arten = w.typen.sorted { $0.n > $1.n }
        let maxN = Double(max(1, arten.map(\.n).max() ?? 1))
        let summe = Double(max(1, w.gesamt))
        return Karte(innen: 18, gleichHoch: true) {
            VStack(alignment: .leading, spacing: 15) {
                Abschnitt(titel: "Angriffsart")
                Segmentleiste(segmente: arten.map { (Double($0.n), p.typFarbe(typIndex($0.id))) }, hoehe: 8)
                ForEach(Array(arten.enumerated()), id: \.offset) { _, a in
                    let f = p.typFarbe(typIndex(a.id))
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 8) {
                            Circle().fill(f).frame(width: 8, height: 8)
                            Text(a.name).font(.system(size: 13.5, weight: .medium)).foregroundStyle(t.text)
                            Spacer(minLength: 6)
                            Text("\(a.n)").font(.system(size: 13.5, weight: .semibold)).monospacedDigit().foregroundStyle(t.text)
                            Text(Zahl.prozent(Double(a.n) / summe, 0))
                                .font(.system(size: 12)).monospacedDigit().foregroundStyle(t.text3)
                                .frame(width: 46, alignment: .trailing)
                        }
                        Balken(anteil: Double(a.n) / maxN, farbe: f, hoehe: 5)
                        if let erklaerung = Self.erklaerung(a.id) {
                            Text(erklaerung)
                                .font(.system(size: 12))
                                .foregroundStyle(t.text3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
    }

    /// Erklärungen der Angriffsarten, wie im Web-Lagebild (ARTEN in kopf.js)
    private static func erklaerung(_ id: String) -> String? {
        switch id {
        case "ssh": return "Anmeldeversuche per SSH, meist durch Durchprobieren von Passwörtern."
        case "web": return "Angriffe auf Webserver: Suche nach bekannten Lücken in Webanwendungen, Passwörter raten."
        case "sip": return "Angriffe auf Telefonanlagen (SIP), oft um auf fremde Kosten zu telefonieren."
        case "mail": return "Angriffe auf Mailserver (SMTP, IMAP): Passwörter raten, Spam einschleusen."
        case "bots": return "Auffällige automatische Zugriffe von Bots und Scannern, oft auf der Suche nach Schwachstellen."
        case "andere": return "Alles übrige, etwa FTP, und Adressen, deren Art nicht bestimmt werden konnte."
        default: return nil
        }
    }

    private func herkunftKarte(_ w: Weltlage, _ t: Thema) -> some View {
        let laender = Array(w.laender.prefix(10))
        let maxP = Double(max(1, laender.map(\.prozent).max() ?? 1))
        return Karte(innen: 18, gleichHoch: true) {
            VStack(alignment: .leading, spacing: 15) {
                Abschnitt(titel: "Herkunft", zusatz: "Anteil der Adressen")
                ForEach(Array(laender.enumerated()), id: \.offset) { _, l in
                    VStack(spacing: 6) {
                        HStack(spacing: 8) {
                            Text(Zahl.flagge(l.code)).font(.system(size: 14))
                            Text(l.name).font(.system(size: 13.5, weight: .medium)).foregroundStyle(t.text)
                            Spacer(minLength: 6)
                            Text("\(l.prozent) %").font(.system(size: 13.5, weight: .semibold)).monospacedDigit().foregroundStyle(t.text)
                        }
                        Balken(anteil: Double(l.prozent) / maxP, farbe: t.akzent.opacity(0.8), hoehe: 5)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var hinweis: some View {
        if let w = daten.welt, w.aus {
            LeerHinweis(symbol: "globe.europe.africa", titel: "Weltkarte im Lagebild aus", text: "Der Lagebild-Kern liefert sie gerade nicht.")
        } else if daten.welt != nil {
            LeerHinweis(symbol: "globe.europe.africa", titel: "Noch keine Angreifer-Daten", text: "Das Lagebild hat noch nichts berechnet.")
        } else {
            LeerHinweis(symbol: "wifi.exclamationmark", titel: "Weltkarte nicht geladen", text: "Der Abruf beim Lagebild ist fehlgeschlagen.")
        }
    }
}
