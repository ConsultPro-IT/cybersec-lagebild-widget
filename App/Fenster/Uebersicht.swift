import SwiftUI

// Bereich „Übersicht“: Gesamturteil der KI, aktiv ausgenutzte Lücken, Zähler, was Aufmerksamkeit braucht, letzte Änderungen.

struct UebersichtAnsicht: View {
    let daten: Daten

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            if let v = daten.lage {
                Urteilskarte(v: v)
                if !daten.ausgenutzt.isEmpty { AusgenutztKarte(befunde: daten.ausgenutzt) }
                Zaehlerleiste(v: v)
                Aufmerksamkeitsliste(eintraege: v.attention ?? [])
                Aenderungsliste(eintraege: v.changes ?? [])
            }
        }
    }
}

// MARK: - Urteil

struct Urteilskarte: View {
    let v: LageView
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        let stufe = Stufe(v.lage?.stufe)
        let f = t.farbe(stufe)
        let ok = (v.okPct ?? 0) / 100
        Karte(innen: 24, toenung: stufe == .ok || stufe == .aus ? nil : f) {
            HStack(alignment: .top, spacing: 26) {
                VStack(alignment: .leading, spacing: 11) {
                    HStack(spacing: 10) {
                        Chip(text: stufe.name, farbe: f, symbol: stufe.symbol)
                        urteilQuelle(t)
                    }
                    Text(v.lage?.titel ?? "Kein Urteil")
                        .font(.system(size: 27, weight: .semibold))
                        .tracking(-0.5)
                        .foregroundStyle(t.text)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(v.lage?.text ?? "")
                        .font(.system(size: 14.5))
                        .lineSpacing(3.5)
                        .foregroundStyle(t.text2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                VStack(spacing: 8) {
                    ZStack {
                        Ring(anteil: ok, farbe: t.ok, linie: 9)
                        VStack(spacing: 0) {
                            Text("\(Int((v.okPct ?? 0).rounded())) %")
                                .font(.system(size: 23, weight: .semibold))
                                .monospacedDigit()
                                .foregroundStyle(t.text)
                            Text("in Ordnung").font(.system(size: 11)).foregroundStyle(t.text3)
                        }
                    }
                    .frame(width: 108, height: 108)
                }
            }
        }
    }

    @ViewBuilder
    private func urteilQuelle(_ t: Thema) -> some View {
        let ki = v.lage?.source == "ki"
        HStack(spacing: 5) {
            Text(ki ? "Urteil der KI" : "Urteil nach Regeln")
            if ki, let a = v.judge?.ageS { Text("· " + Zeit.vorSekunden(a)) }
            if ki, let m = v.judge?.model, let kurz = m.split(separator: "/").last { Text("· " + String(kurz)) }
            if v.judge?.stale == true { Chip(text: "veraltet", farbe: t.warn) }
        }
        .font(.system(size: 12))
        .foregroundStyle(t.text3)
        .lineLimit(1)
    }
}

// MARK: - Aktiv ausgenutzte Lücken

/// Hebt offene Befunde hervor, die laut CISA bereits ausgenutzt werden, auch wenn das Lagebild sie nur als Hinweis wertet.
struct AusgenutztKarte: View {
    let befunde: [Befund]
    @EnvironmentObject private var nav: Navigation
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        Karte(innen: 20, toenung: t.schlecht) {
            HStack(alignment: .top, spacing: 16) {
                Image(systemName: "exclamationmark.shield.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(t.schlecht)
                VStack(alignment: .leading, spacing: 12) {
                    Text(befunde.count == 1 ? "Eine Lücke wird bereits ausgenutzt" : "\(befunde.count) Lücken werden bereits ausgenutzt")
                        .font(.system(size: 16.5, weight: .semibold))
                        .foregroundStyle(t.text)
                    ForEach(befunde) { b in zeile(b, t) }
                    Button {
                        nav.bereich = .schwachstellen
                    } label: {
                        Label("Zu den Schwachstellen", systemImage: "arrow.right")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(t.schlecht)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func zeile(_ b: Befund, _ t: Thema) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(b.titel ?? "").font(.system(size: 13.5, weight: .medium)).foregroundStyle(t.text)
                .fixedSize(horizontal: false, vertical: true)
            Text(erlaeuterung(b))
                .font(.system(size: 13))
                .foregroundStyle(t.text2)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func erlaeuterung(_ b: Befund) -> String {
        var teile = ["Das Lagebild bewertet es als \(Stufe(b.floor).name)"]
        if b.aktion == "ugos_warten" { teile[0] += ", weil für UGOS noch kein passendes Update bereitsteht." } else { teile[0] += "." }
        if b.fixAvailable == true, let fix = b.fixed, let ist = b.installed {
            teile.append("Behoben ab \(b.quelle == "Kernel" ? "Kernel-Version" : "Version") \(fix), installiert ist \(ist).")
        }
        return teile.joined(separator: " ")
    }
}

// MARK: - Zähler

struct Zaehlerleiste: View {
    let v: LageView
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        let c = v.counts
        Karte(innen: 20) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 0) {
                    Kennzahl(wert: "\(c?.ok ?? 0)", titel: "In Ordnung", farbe: t.ok)
                    trenner(t)
                    Kennzahl(wert: "\(c?.hint ?? 0)", titel: "Hinweise", farbe: t.hinweis)
                    trenner(t)
                    Kennzahl(wert: "\(c?.warn ?? 0)", titel: "Warnungen", farbe: t.warn)
                    trenner(t)
                    Kennzahl(wert: "\(c?.crit ?? 0)", titel: "Kritisch", farbe: (c?.crit ?? 0) > 0 ? t.schlecht : t.text3)
                }
                Segmentleiste(segmente: [(Double(c?.ok ?? 0), t.ok), (Double(c?.hint ?? 0), t.hinweis),
                                         (Double(c?.warn ?? 0), t.warn), (Double(c?.crit ?? 0), t.schlecht)])
                HStack(spacing: 6) {
                    Text("\(v.total ?? 0) Prüfungen insgesamt")
                    if let z = v.snoozedCount, z > 0 { Text("· \(z) zurückgestellt") }
                    Spacer()
                }
                .font(.system(size: 12))
                .foregroundStyle(t.text3)
            }
        }
    }

    private func trenner(_ t: Thema) -> some View {
        Rectangle().fill(t.linie).frame(width: 1, height: 48).padding(.horizontal, 18)
    }
}

// MARK: - Aufmerksamkeit

struct Aufmerksamkeitsliste: View {
    let eintraege: [Aufmerksamkeit]

    private var sortiert: [Aufmerksamkeit] {
        eintraege.sorted { ($0.prioritaet ?? 0) > ($1.prioritaet ?? 0) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Abschnitt(titel: "Braucht Aufmerksamkeit", zusatz: eintraege.isEmpty ? nil : "\(eintraege.count) offen")
            if eintraege.isEmpty {
                Karte { Text("Nichts, was Aufmerksamkeit braucht.").font(.system(size: 13.5)) }
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14, alignment: .top), GridItem(.flexible(), spacing: 14, alignment: .top)],
                          spacing: 14) {
                    ForEach(sortiert) { AufmerksamkeitsKarte(a: $0) }
                }
            }
        }
    }
}

struct AufmerksamkeitsKarte: View {
    let a: Aufmerksamkeit
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        let f = t.farbe(Stufe(a.stufe))
        Karte(innen: 16, gleichHoch: true) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 9) {
                    Punkt(farbe: f)
                    Text(a.titel ?? "")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(t.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let w = a.warum, !w.isEmpty {
                    Text(w).font(.system(size: 13.5)).lineSpacing(2).foregroundStyle(t.text2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let h = a.handlung, !h.isEmpty {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "arrow.turn.down.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(t.akzent).padding(.top, 2)
                        Text(h).font(.system(size: 13)).lineSpacing(2).foregroundStyle(t.text)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(t.akzent.opacity(0.09)))
                }
                Spacer(minLength: 0)
                HStack(spacing: 6) {
                    ForEach(a.hosts ?? [], id: \.self) { Chip(text: $0, farbe: t.text2) }
                    Spacer(minLength: 0)
                    if let s = a.firstSeen { Text(Zeit.seit(s)).font(.system(size: 11.5)).foregroundStyle(t.text3) }
                }
            }
        }
    }
}

// MARK: - Änderungen

struct Aenderungsliste: View {
    let eintraege: [Aenderung]
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        let sichtbar = Array(eintraege.prefix(8))
        VStack(alignment: .leading, spacing: 12) {
            Abschnitt(titel: "Zuletzt geändert", zusatz: eintraege.isEmpty ? nil : "\(eintraege.count) Wechsel")
            Karte(innen: 0) {
                VStack(spacing: 0) {
                    if sichtbar.isEmpty {
                        Text("Keine Änderungen.").font(.system(size: 13.5)).foregroundStyle(t.text2).padding(16)
                    }
                    ForEach(Array(sichtbar.enumerated()), id: \.offset) { i, e in
                        if i > 0 { Trenner() }
                        zeile(e, t)
                    }
                }
            }
        }
    }

    private func zeile(_ e: Aenderung, _ t: Thema) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            Text(e.ts.map(Zeit.kurz) ?? "")
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(t.text3)
                .lineLimit(1)
                .fixedSize()
                .frame(width: 104, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(e.name ?? "").font(.system(size: 13.5, weight: .medium)).foregroundStyle(t.text).lineLimit(1)
                if let d = e.detail, !d.isEmpty {
                    Text(d).font(.system(size: 12)).foregroundStyle(t.text3).lineLimit(1).truncationMode(.tail)
                }
            }
            Spacer(minLength: 10)
            HStack(spacing: 6) {
                wechsel(e.von, t)
                Image(systemName: "arrow.right").font(.system(size: 9, weight: .bold)).foregroundStyle(t.text3)
                wechsel(e.nach, t)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
    }

    @ViewBuilder
    private func wechsel(_ roh: String?, _ t: Thema) -> some View {
        if roh == "neu" {
            Chip(text: "neu", farbe: t.akzent)
        } else {
            let s = Stufe(roh)
            Chip(text: s.name, farbe: t.farbe(s))
        }
    }
}
