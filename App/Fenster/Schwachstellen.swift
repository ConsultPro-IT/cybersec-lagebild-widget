import SwiftUI
import AppKit

// Bereich „Schwachstellen“: Befunde des Wächters (aufklappbar), Meldungen für meine Geräte (CISA KEV, BSI/CERT-Bund),
// bestätigte Befunde und der Zustand der Datenquellen.

/// Lesbarer Name zur Geräte-Kennung des Lagebilds; ist keiner bekannt, bleibt die Kennung stehen
func geraeteName(_ id: String?, _ namen: [String: String]) -> String? {
    guard let id, !id.isEmpty else { return nil }
    return namen[id] ?? id
}

/// Texte der empfohlenen Handlung, wie im Web-Lagebild (SEC_ACT)
func aktionText(_ roh: String?) -> String? {
    guard let roh else { return nil }
    let t = ["haltemarkierung": "Haltemarkierung klären, dann updaten", "update": "Update einspielen", "isolieren": "Vom Netz trennen",
             "ersetzen": "Auf unterstützte Version wechseln", "beobachten": "Beobachten", "konfiguration": "Einstellung ändern",
             "nichts": "Nichts zu tun", "ugos_warten": "Auf das nächste UGOS-Update warten"]
    return t[roh] ?? roh
}

/// „2026-11-30T19:44:39Z“ → „30.11.2026“
func isoTag(_ iso: String?) -> String? {
    guard let iso, iso.count >= 10 else { return nil }
    let teile = iso.prefix(10).split(separator: "-")
    guard teile.count == 3 else { return nil }
    return "\(teile[2]).\(teile[1]).\(teile[0])"
}

struct SchwachstellenAnsicht: View {
    let daten: Daten

    var body: some View {
        let namen = daten.hostNamen
        VStack(alignment: .leading, spacing: 26) {
            if let w = daten.waechter {
                Waechterkopf(w: w, offene: daten.offeneBefunde.count)
                Befundliste(titel: "Offene Befunde", befunde: daten.offeneBefunde, bestaetigt: false, namen: namen)
            }
            if let f = daten.fluss, f.aus != true {
                Meldungsfluss(f: f, namen: namen)
            }
            if let w = daten.waechter {
                BestaetigteBefunde(befunde: daten.bestaetigteBefunde, namen: namen)
                Quellenliste(quellen: w.quellen ?? [], kevStand: w.kevStand)
            }
            if daten.waechter == nil && daten.fluss == nil {
                LeerHinweis(symbol: "ladybug", titel: "Keine Wächter-Daten", text: "Der Abruf beim Lagebild ist fehlgeschlagen.")
            }
        }
    }
}

// MARK: - Kopf

struct Waechterkopf: View {
    let w: Waechter
    let offene: Int
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        let z = w.zaehler
        Karte(innen: 20) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top, spacing: 0) {
                    Kennzahl(wert: "\(z?.crit ?? 0)", titel: "Kritisch", farbe: (z?.crit ?? 0) > 0 ? t.schlecht : t.text3)
                    trenner(t)
                    Kennzahl(wert: "\(z?.warn ?? 0)", titel: "Warnungen", farbe: t.warn)
                    trenner(t)
                    Kennzahl(wert: "\(z?.hint ?? 0)", titel: "Hinweise", farbe: t.hinweis)
                    trenner(t)
                    Kennzahl(wert: "\(z?.ack ?? 0)", titel: "Bestätigt", farbe: t.ok, unter: "von Ihnen bewertet")
                }
                Trenner()
                zeilen(t)
            }
        }
    }

    private func zeilen(_ t: Thema) -> some View {
        var teile: [String] = []
        if let v = w.takt?.letzterVorS {
            var s = "Wächter-Lauf \(Zeit.vorSekunden(v))"
            if let d = w.lauf?.dauerS { s += " (\(Int(d.rounded())) s)" }
            teile.append(s)
        }
        if let n = w.takt?.naechsterInS { teile.append("nächster in \(Zeit.dauer(n))") }
        if let k = isoTag(w.kevStand) { teile.append("CISA-KEV-Liste vom \(k)") }
        if let u = w.ugos?.installiert { teile.append("UGOS \(u)" + (w.ugos?.update == true ? ", Update verfügbar" : ", aktuell")) }
        return Text(teile.joined(separator: "  ·  "))
            .font(.system(size: 12.5))
            .foregroundStyle(t.text3)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func trenner(_ t: Thema) -> some View {
        Rectangle().fill(t.linie).frame(width: 1, height: 48).padding(.horizontal, 18)
    }
}

// MARK: - Befunde

struct Befundliste: View {
    let titel: String
    let befunde: [Befund]
    let bestaetigt: Bool
    let namen: [String: String]
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        VStack(alignment: .leading, spacing: 12) {
            Abschnitt(titel: titel, zusatz: "\(befunde.count)")
            Karte(innen: 0) {
                VStack(spacing: 0) {
                    if befunde.isEmpty {
                        HStack(spacing: 10) {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(t.ok)
                            Text("Keine offenen Befunde.").foregroundStyle(t.text)
                        }
                        .font(.system(size: 13.5))
                        .padding(16)
                    }
                    ForEach(Array(befunde.enumerated()), id: \.element.id) { i, b in
                        if i > 0 { Trenner() }
                        BefundZeile(b: b, bestaetigt: bestaetigt, namen: namen)
                    }
                }
            }
        }
    }
}

struct BefundZeile: View {
    let b: Befund
    let bestaetigt: Bool
    let namen: [String: String]
    @StateObject private var offen = Schalter()
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) { offen.an.toggle() }
            } label: {
                kopf(t).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if offen.an { details(t) }
        }
    }

    private func kopf(_ t: Thema) -> some View {
        let s = Stufe(b.floor)
        let meta = [geraeteName(b.host, namen), b.quelle].compactMap { $0 }.joined(separator: " · ")
        return HStack(alignment: .top, spacing: 13) {
            Punkt(farbe: t.farbe(b.kev == true ? .kritisch : s), groesse: 9).padding(.top, 5)
            VStack(alignment: .leading, spacing: 7) {
                Text(b.titel ?? "")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(t.text)
                    .lineLimit(offen.an ? nil : 2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    if b.kev == true { Chip(text: "aktiv ausgenutzt", farbe: t.schlecht, symbol: "flame.fill") }
                    if let e = b.epss, e >= 0.05 { Chip(text: "EPSS " + epssText(e), farbe: e >= 0.5 ? t.schlecht : t.warn) }
                    if let a = aktionText(b.aktion) { Chip(text: a, farbe: t.text2) }
                    if let sw = schwere(b.sev) { Chip(text: "Schwere: \(sw)", farbe: t.text2) }
                    if !meta.isEmpty { Text(meta).font(.system(size: 12)).foregroundStyle(t.text3).lineLimit(1) }
                }
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(t.text3)
                .rotationEffect(.degrees(offen.an ? 90 : 0))
                .padding(.top, 4)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
    }

    private func details(_ t: Thema) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if let d = b.detail, !d.isEmpty {
                Text(d).font(.system(size: 13)).lineSpacing(2).foregroundStyle(t.text2).fixedSize(horizontal: false, vertical: true)
            }
            if let g = bestaetigtGrund {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(t.ok)
                    Text("Bestätigt: \(g)").foregroundStyle(t.text)
                }
                .font(.system(size: 13))
            }
            versionen(t)
            cves(t)
            hinweise(t)
        }
        .padding(.leading, 38)
        .padding(.trailing, 16)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var bestaetigtGrund: String? {
        guard b.acked == true, let g = b.ackReason, !g.isEmpty else { return nil }
        return g
    }

    @ViewBuilder
    private func versionen(_ t: Thema) -> some View {
        let teile = [b.installed.map { "installiert \($0)" },
                     b.fixed.map { "behoben ab \($0)" + (b.fixAvailable == true ? " (verfügbar)" : "") },
                     b.firstSeen.map { "erstmals gesehen " + Zeit.kurz($0) + ", " + Zeit.seit($0) }].compactMap { $0 }
        if !teile.isEmpty {
            Text(teile.joined(separator: "  ·  ")).font(.system(size: 12.5)).foregroundStyle(t.text3)
        }
    }

    @ViewBuilder
    private func cves(_ t: Thema) -> some View {
        let alle = b.cves ?? []
        if !alle.isEmpty {
            let sichtbar = Array(alle.prefix(10))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 128), spacing: 6, alignment: .leading)], alignment: .leading, spacing: 6) {
                ForEach(sichtbar, id: \.self) { c in
                    Text(c)
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundStyle(ausgenutzt(c) ? t.schlecht : t.text2)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill((ausgenutzt(c) ? t.schlecht : t.text2).opacity(0.12)))
                }
                if alle.count > sichtbar.count {
                    Text("+ \(alle.count - sichtbar.count) weitere").font(.system(size: 12)).foregroundStyle(t.text3)
                }
            }
        }
    }

    @ViewBuilder
    private func hinweise(_ t: Thema) -> some View {
        let liste = Array((b.advisories ?? []).prefix(4))
        if !liste.isEmpty {
            VStack(alignment: .leading, spacing: 9) {
                ForEach(liste) { a in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(a.kennung)
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundStyle(a.kev == true ? t.schlecht : t.text2)
                            .frame(width: 124, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) {
                            if let s = a.summary, !s.isEmpty {
                                Text(s).font(.system(size: 12.5)).foregroundStyle(t.text2).fixedSize(horizontal: false, vertical: true)
                            }
                            if let p = a.patched { Text("behoben ab \(p)").font(.system(size: 11.5)).foregroundStyle(t.text3) }
                        }
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(t.flaeche))
        }
    }

    private func ausgenutzt(_ cve: String) -> Bool {
        (b.advisories ?? []).contains { $0.kennung == cve && $0.kev == true }
    }

    private func epssText(_ e: Double) -> String {
        if e >= 0.995 { return "über 99 %" }
        return Zahl.prozent(e, e < 0.1 ? 1 : 0)
    }

    private func schwere(_ roh: String?) -> String? {
        switch roh {
        case "critical": return "kritisch"
        case "high": return "hoch"
        case "medium": return "mittel"
        case "low": return "niedrig"
        default: return nil
        }
    }
}

// MARK: - Bestätigt

struct BestaetigteBefunde: View {
    let befunde: [Befund]
    let namen: [String: String]
    @StateObject private var offen = Schalter()
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        if !befunde.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) { offen.an.toggle() }
                } label: {
                    HStack {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                            .rotationEffect(.degrees(offen.an ? 90 : 0))
                        Text("BESTÄTIGT, \(befunde.count) VON IHNEN BEWERTET")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(1.1)
                        Spacer()
                        Text(offen.an ? "Ausblenden" : "Anzeigen").font(.system(size: 12))
                    }
                    .foregroundStyle(t.text3)
                    .padding(.horizontal, 2)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if offen.an { Befundliste(titel: "Bestätigte Befunde", befunde: befunde, bestaetigt: true, namen: namen) }
            }
        }
    }
}

// MARK: - Meldungen für meine Geräte

struct Meldungsfluss: View {
    let f: Meldefluss
    let namen: [String: String]
    @StateObject private var alle = Schalter()
    @Environment(\.colorScheme) private var schema

    private var zeitraum: String? {
        guard let von = isoTag(f.von), let bis = isoTag(f.bis) else { return nil }
        return "\(von.prefix(6)) bis \(bis)"
    }

    private func geraet(_ id: String) -> String { f.geraete?.first { $0.id == id }?.name ?? namen[id] ?? id }

    var body: some View {
        let t = Thema.fuer(schema)
        let ereignisse = Array((f.ereignisse ?? []).reversed())
        let sichtbar = alle.an ? ereignisse : Array(ereignisse.prefix(8))
        VStack(alignment: .leading, spacing: 12) {
            Abschnitt(titel: "Meldungen für meine Geräte", zusatz: zeitraum)
            Karte(innen: 20) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top, spacing: 0) {
                        Kennzahl(wert: "\(f.gesehen ?? 0)", titel: "Meldungen gesehen", farbe: t.text, unter: "CISA KEV, BSI/CERT-Bund")
                        trenner(t)
                        Kennzahl(wert: "\(f.fremd ?? 0)", titel: "nicht in Ihrem Netz", farbe: t.text3)
                        trenner(t)
                        Kennzahl(wert: "\(f.passend ?? 0)", titel: "treffen Ihren Bestand", farbe: t.hinweis)
                        trenner(t)
                        Kennzahl(wert: "\(f.offen ?? 0)", titel: "noch nicht eingeordnet", farbe: (f.offen ?? 0) > 0 ? t.warn : t.ok)
                    }
                    if let g = f.geraete, !g.isEmpty {
                        Trenner()
                        HStack(spacing: 8) {
                            Text("Bestand:").font(.system(size: 12.5)).foregroundStyle(t.text3)
                            ForEach(g) { x in Chip(text: "\(x.name ?? x.id) · \(x.komp ?? 0)", farbe: t.text2) }
                            Spacer(minLength: 0)
                        }
                    }
                }
            }
            Karte(innen: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(sichtbar.enumerated()), id: \.offset) { i, e in
                        if i > 0 { Trenner() }
                        zeile(e, t)
                    }
                    if ereignisse.count > 8 {
                        Trenner()
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) { alle.an.toggle() }
                        } label: {
                            Text(alle.an ? "Weniger anzeigen" : "Alle \(ereignisse.count) Meldungen anzeigen")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(t.akzent)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func zeile(_ e: Ereignis, _ t: Thema) -> some View {
        let s = Stufe(e.urteil)
        let gedimmt = e.art == "buendel"
        let quelle = e.quelle == "kev" ? "CISA KEV" : (e.quelle == "bsi" ? "BSI · CERT-Bund" : (e.quelle ?? ""))
        return HStack(alignment: .top, spacing: 14) {
            Text(e.zeit ?? "")
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(t.text3)
                .lineLimit(1)
                .frame(width: 104, alignment: .leading)
                .padding(.top, 1)
            Punkt(farbe: t.farbe(s), groesse: 8).padding(.top, 5)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(e.titel ?? "").font(.system(size: 13.5, weight: .medium)).foregroundStyle(gedimmt ? t.text2 : t.text)
                    if let k = e.kennung, !k.isEmpty {
                        Text(k).font(.system(size: 11.5, design: .monospaced)).foregroundStyle(t.text3)
                    }
                }
                if let tx = e.text, !tx.isEmpty {
                    Text(tx).font(.system(size: 12.5)).lineSpacing(1.5).foregroundStyle(t.text3).fixedSize(horizontal: false, vertical: true)
                }
                if let z = e.ziele, !z.isEmpty {
                    HStack(spacing: 6) {
                        Text("betrifft").font(.system(size: 11.5)).foregroundStyle(t.text3)
                        ForEach(z, id: \.self) { Chip(text: geraet($0), farbe: t.farbe(s == .aus ? .hinweis : s)) }
                    }
                }
            }
            Spacer(minLength: 8)
            if !quelle.isEmpty { Chip(text: quelle, farbe: t.text2) }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private func trenner(_ t: Thema) -> some View {
        Rectangle().fill(t.linie).frame(width: 1, height: 52).padding(.horizontal, 16)
    }
}

// MARK: - Datenquellen

struct Quellenliste: View {
    let quellen: [Datenquelle]
    let kevStand: String?
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        let fehler = quellen.filter { $0.fehler != nil }.count
        VStack(alignment: .leading, spacing: 12) {
            Abschnitt(titel: "Datenquellen des Wächters",
                      zusatz: quellen.isEmpty ? nil : (fehler == 0 ? "\(quellen.count), alle ohne Fehler" : "\(fehler) von \(quellen.count) mit Fehler"))
            Karte(innen: 16) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 10, alignment: .leading)], alignment: .leading, spacing: 10) {
                    ForEach(quellen) { q in
                        HStack(spacing: 8) {
                            Punkt(farbe: q.fehler == nil ? t.ok : t.warn, groesse: 7)
                            Text(q.name ?? "").font(.system(size: 12.5, weight: .medium)).foregroundStyle(t.text).lineLimit(1)
                            Spacer(minLength: 4)
                            if let ok = q.ok {
                                Text(Zeit.vor(Date(timeIntervalSince1970: ok))).font(.system(size: 11.5)).foregroundStyle(t.text3)
                            }
                        }
                    }
                }
            }
        }
    }
}
