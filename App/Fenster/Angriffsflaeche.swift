import SwiftUI

// Bereich „Angriffsfläche“: Soll gegen Ist je Dienst und Gerät (Anmeldeprüfung des Lagebilds, exposure.py).
// Zeigt, was ein Angreifer im Heimnetz erreichen kann und ob das so vorgesehen ist.

struct AngriffsflaecheAnsicht: View {
    let daten: Daten

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            if let f = daten.flaeche {
                Flaechenkopf(f: f)
                FlaechenGeraeteliste(geraete: f.geraete ?? [])
            } else {
                LeerHinweis(symbol: "scope", titel: "Keine Daten zur Angriffsfläche", text: "Der Abruf beim Lagebild ist fehlgeschlagen.")
            }
        }
    }
}

/// Beschriftung und Stufe eines geprüften Dienstes, wie im Web-Lagebild (expLabel)
func dienstBewertung(_ d: Dienst) -> (text: String, stufe: Stufe) {
    switch d.status {
    case "abweichung":
        if d.ist == "einrichtung_offen" { return ("Einrichtung offen", .kritisch) }
        return (d.soll == "aus" ? "läuft, soll aus sein" : "ohne Anmeldung", .kritisch)
    case "unklar": return ("unklar", .warnung)
    case "fehlt": return ("antwortet nicht", .warnung)
    case "ungeprueft": return ("nicht prüfbar", .aus)
    default:
        switch d.soll {
        case "anmeldung": return ("geschützt", .ok)
        case "offen": return ("bewusst offen", .hinweis)
        case "aus": return ("abgeschaltet", .ok)
        default: return ("in Ordnung", .ok)
        }
    }
}

// MARK: - Kopf

struct Flaechenkopf: View {
    let f: Angriffsflaeche
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        let s = f.summe
        let offen = (s?.ohneAnmeldung ?? 0) + (s?.einrichtungOffen ?? 0)
        Karte(innen: 20) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 10) {
                    Image(systemName: offen == 0 ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(offen == 0 ? t.ok : t.schlecht)
                    Text(offen == 0 ? "Kein ungeschützter Dienst erkannt"
                                     : (offen == 1 ? "Ein Dienst ist ohne Anmeldung erreichbar" : "\(offen) Dienste sind ohne Anmeldung erreichbar"))
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(t.text)
                }
                Trenner()
                HStack(spacing: 0) {
                    Kennzahl(wert: "\(s?.geschuetzt ?? 0)", titel: "geschützt", farbe: t.ok)
                    trenner(t)
                    Kennzahl(wert: "\(s?.bewusstOffen ?? 0)", titel: "bewusst offen", farbe: t.hinweis)
                    trenner(t)
                    Kennzahl(wert: "\(s?.unklar ?? 0)", titel: "unklar", farbe: (s?.unklar ?? 0) > 0 ? t.warn : t.text3)
                    trenner(t)
                    Kennzahl(wert: "\(s?.fehlt ?? 0)", titel: "antworten nicht", farbe: (s?.fehlt ?? 0) > 0 ? t.warn : t.text3)
                    trenner(t)
                    Kennzahl(wert: "\(s?.ungeprueft ?? 0)", titel: "nicht prüfbar", farbe: t.text3)
                }
                fuss(s, t)
            }
        }
    }

    private func fuss(_ s: FlaechenSumme?, _ t: Thema) -> some View {
        var teile: [String] = []
        let offenGeblieben = (s?.unklar ?? 0) + (s?.ungeprueft ?? 0)
        if offenGeblieben > 0 { teile.append("\(offenGeblieben) Dienste ließen sich nicht abschließend prüfen") }
        if let g = f.geprueft { teile.append("Geprüft " + Zeit.vor(Date(timeIntervalSince1970: g))) }
        if let st = isoTag(f.standSoll) { teile.append("Soll-Liste vom \(st)") }
        if let u = s?.unerwartet, u > 0 { teile.append("\(u) unerwartete Ports") }
        if let a = s?.abweichungen, a > 0 { teile.append((a == 1 ? "1 Abweichung" : "\(a) Abweichungen") + ", davon \(s?.bekannteAbweichungen ?? 0) bekannt") }
        return Text(teile.joined(separator: "  ·  ")).font(.system(size: 12.5)).foregroundStyle(t.text3)
    }

    private func trenner(_ t: Thema) -> some View {
        Rectangle().fill(t.linie).frame(width: 1, height: 48).padding(.horizontal, 14)
    }
}

// MARK: - Geräte

struct FlaechenGeraeteliste: View {
    let geraete: [FlaechenGeraet]

    /// Geräte mit Auffälligkeiten zuerst
    private var sortiert: [FlaechenGeraet] {
        func rang(_ g: FlaechenGeraet) -> Int {
            let st = (g.dienste ?? []).map { $0.status ?? "" }
            if st.contains("abweichung") { return 0 }
            if st.contains("unklar") || st.contains("fehlt") { return 1 }
            if st.contains("ok") { return 2 }
            return 3
        }
        return geraete.enumerated().sorted { a, b in
            let ra = rang(a.element), rb = rang(b.element)
            return ra != rb ? ra < rb : a.offset < b.offset
        }.map(\.element)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Abschnitt(titel: "Dienste je Gerät", zusatz: "\(geraete.count) Geräte")
            VStack(spacing: 12) {
                ForEach(sortiert) { GeraetFlaeche(g: $0) }
            }
        }
    }
}

struct GeraetFlaeche: View {
    let g: FlaechenGeraet
    @StateObject private var offen: Schalter
    @Environment(\.colorScheme) private var schema

    init(g: FlaechenGeraet) {
        self.g = g
        // Aufgeklappt nur, wenn ein Dienst ohne Anmeldung oder entgegen der Soll-Liste läuft; alles andere zeigt die Kopfzeile.
        let abweichung = (g.dienste ?? []).contains { $0.status == "abweichung" }
        _offen = StateObject(wrappedValue: Schalter(abweichung))
    }

    var body: some View {
        let t = Thema.fuer(schema)
        Karte(innen: 0) {
            VStack(spacing: 0) {
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) { offen.an.toggle() }
                } label: {
                    kopf(t).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if offen.an {
                    VStack(spacing: 0) {
                        ForEach(g.dienste ?? []) { d in
                            Trenner()
                            zeile(d, t)
                        }
                    }
                }
            }
        }
    }

    private func kopf(_ t: Thema) -> some View {
        let dienste = g.dienste ?? []
        func anzahl(_ st: String) -> Double { Double(dienste.filter { $0.status == st }.count) }
        var teile: [String] = [g.ip ?? "", dienste.count == 1 ? "1 Dienst" : "\(dienste.count) Dienste"].filter { !$0.isEmpty }
        for (st, text) in [("abweichung", "ohne Anmeldung"), ("unklar", "unklar"), ("fehlt", "antworten nicht")] where anzahl(st) > 0 {
            teile.append("\(Int(anzahl(st))) \(text)")
        }
        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(g.name ?? g.ip ?? "?").font(.system(size: 15, weight: .semibold)).foregroundStyle(t.text)
                Text(teile.joined(separator: " · "))
                    .font(.system(size: 12.5)).foregroundStyle(t.text3)
            }
            Spacer(minLength: 12)
            Segmentleiste(segmente: [(anzahl("abweichung"), t.schlecht), (anzahl("fehlt"), t.warn), (anzahl("unklar"), t.warn.opacity(0.6)),
                                     (anzahl("ok"), t.ok), (anzahl("ungeprueft"), t.text3.opacity(0.6))], hoehe: 7)
                .frame(width: 170)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(t.text3)
                .rotationEffect(.degrees(offen.an ? 90 : 0))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private func zeile(_ d: Dienst, _ t: Thema) -> some View {
        let b = dienstBewertung(d)
        let f = b.stufe == .aus ? t.text3 : t.farbe(b.stufe)
        var unter = "Soll: " + (d.sollText ?? d.soll ?? "–")
        if let beleg = d.beleg, !beleg.isEmpty { unter += " · " + beleg }
        return HStack(alignment: .top, spacing: 14) {
            Text(d.port.map { String($0) } ?? "")
                .font(.system(size: 12.5, design: .monospaced))
                .foregroundStyle(t.text3)
                .frame(width: 48, alignment: .trailing)
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 3) {
                Text(d.name ?? "").font(.system(size: 13.5, weight: .medium)).foregroundStyle(t.text)
                Text(unter).font(.system(size: 12)).foregroundStyle(t.text3).lineLimit(2).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Chip(text: b.text, farbe: f)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}
