import SwiftUI

// Bereich „Netz“: Geräte im Heimnetz (bekannt und unbekannt), Hinweise zum Netz, Internetanschluss mit Verlauf.

/// SF-Symbol zur Geräteart des Lagebilds
func geraeteSymbol(_ art: String?) -> String {
    switch art {
    case "server": return "server.rack"
    case "tablet": return "ipad"
    case "phone": return "iphone"
    case "wifi": return "wifi"
    case "computer": return "laptopcomputer"
    case "console": return "gamecontroller"
    case "home": return "house"
    case "tv": return "tv"
    case "watch": return "applewatch"
    case "router": return "wifi.router"
    case "printer": return "printer"
    default: return "questionmark.circle"
    }
}

struct NetzAnsicht: View {
    let daten: Daten

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            if let v = daten.lage {
                NetzKopf(v: v)
                if let u = v.devices?.unknown, !u.isEmpty {
                    UnbekannteGeraete(liste: u, probleme: v.net?.problems ?? [])
                }
                Netzhinweise(probleme: (v.net?.problems ?? []).filter { !($0.name ?? "").hasPrefix("Unbekanntes Ger") })
                if let i = v.internet { InternetKarte(i: i) }
                GeraeteRaster(alive: v.devices?.alive ?? [])
            } else {
                LeerHinweis(symbol: "network", titel: "Keine Netzdaten", text: "Der Abruf beim Lagebild ist fehlgeschlagen.")
            }
        }
    }
}

// MARK: - Kopf

struct NetzKopf: View {
    let v: LageView
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        let n = v.net
        let unbekannt = v.devices?.unknown?.count ?? n?.unknown ?? 0
        Karte(innen: 20) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 0) {
                    Kennzahl(wert: "\(n?.alive ?? 0)", titel: "Geräte online", farbe: t.ok)
                    trenner(t)
                    Kennzahl(wert: "\(n?.known ?? 0)", titel: "davon bekannt", farbe: t.text)
                    trenner(t)
                    Kennzahl(wert: "\(unbekannt)", titel: "unbekannt", farbe: unbekannt > 0 ? t.hinweis : t.ok)
                    trenner(t)
                    Kennzahl(wert: "\(n?.portsHosts ?? 0)", titel: "Geräte mit Port-Prüfung", farbe: t.text)
                }
                if let s = n?.scanAgeS {
                    Trenner()
                    Text("Letzter Netzscan \(Zeit.vorSekunden(s))").font(.system(size: 12.5)).foregroundStyle(t.text3)
                }
            }
        }
    }

    private func trenner(_ t: Thema) -> some View {
        Rectangle().fill(t.linie).frame(width: 1, height: 48).padding(.horizontal, 18)
    }
}

// MARK: - Unbekannte Geräte

struct UnbekannteGeraete: View {
    let liste: [Geraet]
    let probleme: [Problem]
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        VStack(alignment: .leading, spacing: 12) {
            Abschnitt(titel: "Unbekannte Geräte", zusatz: "\(liste.count)")
            Karte(innen: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(liste.enumerated()), id: \.element.id) { i, g in
                        if i > 0 { Trenner() }
                        zeile(g, t)
                    }
                }
            }
        }
    }

    private func zeile(_ g: Geraet, _ t: Thema) -> some View {
        let name = g.name ?? g.ip ?? "?"
        let passend = probleme.first { ($0.name ?? "").hasSuffix(name) }?.detail
        let unter = passend ?? [g.ip, g.mac.map { "MAC \($0)" }].compactMap { $0 }.joined(separator: " · ")
        return HStack(spacing: 14) {
            Image(systemName: geraeteSymbol(g.kind))
                .font(.system(size: 15))
                .foregroundStyle(t.hinweis)
                .frame(width: 34, height: 34)
                .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(t.hinweis.opacity(0.14)))
            VStack(alignment: .leading, spacing: 3) {
                Text(name).font(.system(size: 14, weight: .medium)).foregroundStyle(t.text)
                Text(unter).font(.system(size: 12.5)).foregroundStyle(t.text3).lineLimit(1)
            }
            Spacer(minLength: 8)
            if g.istPrivat == true { Chip(text: "private MAC-Adresse", farbe: t.text2) }
            if let v = g.vendor, !v.isEmpty { Chip(text: v, farbe: t.text2) }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

// MARK: - Hinweise

struct Netzhinweise: View {
    let probleme: [Problem]
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        if !probleme.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Abschnitt(titel: "Hinweise zum Netz", zusatz: "\(probleme.count)")
                Karte(innen: 0) {
                    VStack(spacing: 0) {
                        ForEach(Array(probleme.enumerated()), id: \.offset) { i, p in
                            if i > 0 { Trenner() }
                            HStack(alignment: .top, spacing: 12) {
                                Punkt(farbe: t.farbe(Stufe(p.sev)), groesse: 9).padding(.top, 5)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(p.name ?? "").font(.system(size: 14, weight: .medium)).foregroundStyle(t.text)
                                    if let d = p.detail, !d.isEmpty {
                                        Text(d).font(.system(size: 12.5)).foregroundStyle(t.text3).fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Internet

struct InternetKarte: View {
    let i: Internet
    @Environment(\.colorScheme) private var schema

    var body: some View {
        let t = Thema.fuer(schema)
        VStack(alignment: .leading, spacing: 12) {
            Abschnitt(titel: "Internetanschluss", zusatz: zusatz)
            Karte(innen: 20) {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .top, spacing: 0) {
                        Kennzahl(wert: Zahl.dez(i.dl ?? 0, 0), titel: "Mbit/s herunter", farbe: t.akzent, unter: i.avgDl.map { "Schnitt \(Zahl.dez($0, 0))" })
                        trenner(t)
                        Kennzahl(wert: Zahl.dez(i.ul ?? 0, 0), titel: "Mbit/s hoch", farbe: t.akzent2, unter: i.avgUl.map { "Schnitt \(Zahl.dez($0, 0))" })
                        trenner(t)
                        Kennzahl(wert: Zahl.dez(i.ping ?? 0, 1), titel: "ms Antwortzeit", farbe: t.text)
                    }
                    HStack(alignment: .top, spacing: 20) {
                        verlauf("Download", i.seriesDl ?? [], t.akzent, t)
                        verlauf("Upload", i.seriesUl ?? [], t.akzent2, t)
                    }
                }
            }
        }
    }

    private var zusatz: String? {
        var teile: [String] = []
        if let n = i.n { teile.append("\(n) Messungen") }
        if let f = i.firstTs { teile.append("seit \(Zeit.tag(f).prefix(6))") }
        if let ts = i.ts { teile.append("zuletzt " + Zeit.vor(Date(timeIntervalSince1970: ts))) }
        return teile.isEmpty ? nil : teile.joined(separator: " · ")
    }

    private func verlauf(_ titel: String, _ werte: [Double], _ farbe: Color, _ t: Thema) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(titel).font(.system(size: 12.5, weight: .medium)).foregroundStyle(t.text2)
            Verlauf(werte: werte, farbe: farbe, untergrenze: 0)
                .frame(height: 78)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func trenner(_ t: Thema) -> some View {
        Rectangle().fill(t.linie).frame(width: 1, height: 52).padding(.horizontal, 18)
    }
}

// MARK: - Geräte im Netz

struct GeraeteRaster: View {
    let alive: [Geraet]
    @Environment(\.colorScheme) private var schema

    /// Nach IP-Adresse sortiert (Geräte ohne Adresse zuletzt)
    private var sortiert: [Geraet] {
        func schluessel(_ g: Geraet) -> [Int] {
            let teile = (g.ip ?? "").split(separator: ".").compactMap { Int($0) }
            return teile.count == 4 ? teile : [999, 999, 999, 999]
        }
        return alive.sorted { schluessel($0).lexicographicallyPrecedes(schluessel($1)) }
    }

    var body: some View {
        let t = Thema.fuer(schema)
        VStack(alignment: .leading, spacing: 12) {
            Abschnitt(titel: "Geräte im Netz", zusatz: "\(alive.count) online")
            Karte(innen: 16) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 250), spacing: 14, alignment: .leading)], alignment: .leading, spacing: 14) {
                    ForEach(sortiert) { g in
                        HStack(spacing: 11) {
                            Image(systemName: geraeteSymbol(g.kind))
                                .font(.system(size: 13))
                                .foregroundStyle(g.known == true ? t.text2 : t.hinweis)
                                .frame(width: 30, height: 30)
                                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(g.known == true ? t.flaeche2 : t.hinweis.opacity(0.14)))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(g.name ?? g.ip ?? "?").font(.system(size: 13, weight: .medium)).foregroundStyle(t.text).lineLimit(1)
                                Text((g.ip ?? "").isEmpty ? "keine Adresse" : (g.ip ?? "")).font(.system(size: 11.5, design: .monospaced)).foregroundStyle(t.text3)
                            }
                            Spacer(minLength: 0)
                        }
                    }
                }
            }
        }
    }
}
