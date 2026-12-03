import SwiftUI

// Bereich „Systeme“: Gesamtstand der Prüfungen, was auffällt, und je Rechner Auslastung, Kennwerte und Probleme.

struct SystemeAnsicht: View {
    let daten: Daten

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            if let v = daten.lage {
                if let ops = v.ops { Betriebskopf(ops: ops) }
                if let issues = v.ops?.issues, !issues.isEmpty { Auffaelliges(issues: issues) }
                Rechnerliste(kacheln: v.tiles ?? [])
            } else {
                LeerHinweis(symbol: "server.rack", titel: "Keine Betriebsdaten", text: "Der Abruf beim Lagebild ist fehlgeschlagen.")
            }
        }
    }
}

// MARK: - Kopf

struct Betriebskopf: View {
    let ops: Betrieb
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        let s = ops.summary
        let anteil = (ops.pct ?? 0) / 100
        Karte(innen: 22) {
            HStack(alignment: .center, spacing: 28) {
                ZStack {
                    Ring(anteil: anteil, farbe: anteil >= 0.95 ? t.ok : t.warn, linie: 9)
                    VStack(spacing: 0) {
                        Text("\(Int((ops.pct ?? 0).rounded())) %").font(.system(size: 23, weight: .semibold)).monospacedDigit().foregroundStyle(t.text)
                        Text("in Ordnung").font(.system(size: 11)).foregroundStyle(t.text3)
                    }
                }
                .frame(width: 108, height: 108)
                VStack(alignment: .leading, spacing: 14) {
                    Text("\(s?.ok ?? 0) von \(s?.total ?? 0) Prüfungen in Ordnung")
                        .font(.system(size: 19, weight: .semibold))
                        .tracking(-0.2)
                        .foregroundStyle(t.text)
                    HStack(spacing: 8) {
                        ForEach(ops.hosts ?? []) { h in hostChip(h, t) }
                    }
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func hostChip(_ h: BetriebHost, _ t: Thema) -> some View {
        let s = Stufe(h.lv)
        let farbe = s == .aus ? t.text3 : t.farbe(s)
        let beschriftung = (h.label ?? "").isEmpty ? (h.name ?? h.id) : "\(h.name ?? h.id) \(h.label ?? "")"
        return Chip(text: beschriftung, farbe: farbe)
    }
}

// MARK: - Auffälliges

struct Auffaelliges: View {
    let issues: [BetriebProblem]
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        VStack(alignment: .leading, spacing: 12) {
            Abschnitt(titel: "Auffällig", zusatz: "\(issues.count)")
            Karte(innen: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(issues.enumerated()), id: \.element.id) { i, p in
                        if i > 0 { Trenner() }
                        HStack(alignment: .top, spacing: 12) {
                            Punkt(farbe: t.farbe(Stufe(p.lv)), groesse: 9).padding(.top, 5)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(p.name ?? "").font(.system(size: 14, weight: .medium)).foregroundStyle(t.text)
                                if let d = p.detail, !d.isEmpty {
                                    Text(d).font(.system(size: 12.5)).foregroundStyle(t.text3).fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            Spacer(minLength: 8)
                            if let h = p.host { Chip(text: h, farbe: t.text2) }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    }
                }
            }
        }
    }
}

// MARK: - Rechner

struct Rechnerliste: View {
    let kacheln: [Kachel]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Abschnitt(titel: "Rechner", zusatz: "\(kacheln.count)")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14, alignment: .top), GridItem(.flexible(), spacing: 14, alignment: .top)],
                      spacing: 14) {
                ForEach(kacheln) { RechnerKarte(k: $0) }
            }
        }
    }
}

struct RechnerKarte: View {
    let k: Kachel
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        let s = Stufe(k.stufe)
        Karte(innen: 18, gleichHoch: true) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 10) {
                    Punkt(farbe: t.farbe(s), groesse: 9).padding(.top, 6)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(k.label ?? k.id).font(.system(size: 16, weight: .semibold)).foregroundStyle(t.text)
                        if let d = k.desc { Text(d).font(.system(size: 12.5)).foregroundStyle(t.text3) }
                    }
                    Spacer(minLength: 6)
                    Chip(text: (k.auffaellig ?? 0) > 0 ? "\(k.auffaellig ?? 0) auffällig" : s.name, farbe: t.farbe(s == .aus ? .aus : ((k.auffaellig ?? 0) > 0 ? .warnung : .ok)))
                }
                ForEach(Array((k.bars ?? []).enumerated()), id: \.offset) { _, m in messwert(m, t) }
                if let st = k.stats, !st.isEmpty { kennwerte(st, t) }
                if let p = k.probleme, !p.isEmpty { probleme(p, t) }
                Spacer(minLength: 0)
            }
        }
    }

    private func messwert(_ m: Messwert, _ t: Thema) -> some View {
        let f = t.farbe(Stufe(m.sev))
        let wert = m.value ?? 0
        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(m.label ?? "").font(.system(size: 12.5)).foregroundStyle(t.text2)
                    Spacer()
                    Text(Zahl.dez(wert, 0) + (m.unit.map { " " + $0 } ?? ""))
                        .font(.system(size: 13, weight: .semibold)).monospacedDigit().foregroundStyle(t.text)
                }
                Balken(anteil: wert / 100, farbe: f, hoehe: 5)
            }
            if let reihe = m.series, reihe.count > 1 {
                Verlauf(werte: reihe, farbe: f, untergrenze: 0, obergrenze: 100)
                    .frame(width: 84, height: 30)
            }
        }
    }

    private func kennwerte(_ st: [Kennwert], _ t: Thema) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 10, alignment: .leading)], alignment: .leading, spacing: 8) {
            ForEach(Array(st.enumerated()), id: \.offset) { _, x in
                VStack(alignment: .leading, spacing: 1) {
                    Text(x.value ?? "").font(.system(size: 14, weight: .semibold)).monospacedDigit()
                        .foregroundStyle(x.sev == nil ? t.text : t.farbe(Stufe(x.sev)))
                    Text(x.label ?? "").font(.system(size: 11.5)).foregroundStyle(t.text3)
                }
            }
        }
    }

    private func probleme(_ p: [Problem], _ t: Thema) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(p.enumerated()), id: \.offset) { _, x in
                HStack(alignment: .top, spacing: 9) {
                    Punkt(farbe: t.farbe(Stufe(x.sev)), groesse: 7).padding(.top, 5)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(x.name ?? "").font(.system(size: 13, weight: .medium)).foregroundStyle(t.text)
                        if let d = x.detail, !d.isEmpty {
                            Text(d).font(.system(size: 12)).foregroundStyle(t.text3).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(t.warn.opacity(0.09)))
    }
}
