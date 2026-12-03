import SwiftUI

// Farben und Stufen des Fensters. Gleiche Farbwelt wie das Web-Lagebild (lagebild.css: --bg, --surface, --line, --ok, --warn, --bad),
// dunkel als Standard, hell automatisch nach Systemeinstellung.

/// Schweregrad einer Meldung, vereinheitlicht aus den Texten des Lagebilds („ok“, „hint“, „warn“, „crit“, „idle“ …).
enum Stufe: Int, Comparable {
    case kritisch = 0, warnung, hinweis, ok, aus

    init(_ roh: String?) {
        switch roh?.lowercased() {
        case "ok": self = .ok
        case "hint", "hinweis", "info": self = .hinweis
        case "warn", "warnung": self = .warnung
        case "crit", "fail", "bad", "kritisch": self = .kritisch
        default: self = .aus
        }
    }

    static func < (a: Stufe, b: Stufe) -> Bool { a.rawValue < b.rawValue }

    var name: String {
        switch self {
        case .kritisch: return "Kritisch"
        case .warnung: return "Warnung"
        case .hinweis: return "Hinweis"
        case .ok: return "In Ordnung"
        case .aus: return "Aus"
        }
    }

    var symbol: String {
        switch self {
        case .kritisch: return "exclamationmark.octagon.fill"
        case .warnung: return "exclamationmark.triangle.fill"
        case .hinweis: return "info.circle.fill"
        case .ok: return "checkmark.circle.fill"
        case .aus: return "moon.zzz.fill"
        }
    }
}

struct Thema {
    let dunkel: Bool
    let hintergrund: Color
    let seitenleiste: Color
    let flaeche: Color
    let flaeche2: Color
    let linie: Color
    let linieStark: Color
    let text: Color
    let text2: Color
    let text3: Color
    let akzent: Color
    let akzent2: Color
    let ok: Color
    let warn: Color
    let schlecht: Color
    let hinweis: Color
    let glow1: Color
    let glow2: Color
    let schatten: Color

    func farbe(_ s: Stufe) -> Color {
        switch s {
        case .kritisch: return schlecht
        case .warnung: return warn
        case .hinweis: return hinweis
        case .ok: return ok
        case .aus: return text3
        }
    }

    static let dunkelThema = Thema(
        dunkel: true,
        hintergrund: Color(hex: 0x070a12), seitenleiste: Color(hex: 0x0a0e19),
        flaeche: Color.white.opacity(0.045), flaeche2: Color.white.opacity(0.08),
        linie: Color.white.opacity(0.09), linieStark: Color.white.opacity(0.18),
        text: Color(hex: 0xeef1f8), text2: Color(hex: 0xa9b2c6), text3: Color(hex: 0x7b869b),
        akzent: Color(hex: 0x8b9cff), akzent2: Color(hex: 0x5eead4),
        ok: Color(hex: 0x34d399), warn: Color(hex: 0xfbbf24), schlecht: Color(hex: 0xf87171), hinweis: Color(hex: 0x8b9cff),
        glow1: Color(.sRGB, red: 120 / 255, green: 140 / 255, blue: 1, opacity: 0.15),
        glow2: Color(.sRGB, red: 94 / 255, green: 234 / 255, blue: 212 / 255, opacity: 0.08),
        schatten: Color.black.opacity(0.35))

    static let hellThema = Thema(
        dunkel: false,
        hintergrund: Color(hex: 0xeef1f8), seitenleiste: Color(hex: 0xe5e9f4),
        flaeche: Color.white.opacity(0.78), flaeche2: Color.white,
        linie: Color(hex: 0x0f172a).opacity(0.09), linieStark: Color(hex: 0x0f172a).opacity(0.2),
        text: Color(hex: 0x0f172a), text2: Color(hex: 0x46546b), text3: Color(hex: 0x5f6d84),
        akzent: Color(hex: 0x4a56d0), akzent2: Color(hex: 0x0d8a7e),
        ok: Color(hex: 0x059669), warn: Color(hex: 0xb45309), schlecht: Color(hex: 0xdc2626), hinweis: Color(hex: 0x4a56d0),
        glow1: Color(.sRGB, red: 99 / 255, green: 102 / 255, blue: 241 / 255, opacity: 0.15),
        glow2: Color(.sRGB, red: 20 / 255, green: 184 / 255, blue: 166 / 255, opacity: 0.11),
        schatten: Color(hex: 0x0f172a).opacity(0.12))

    static func fuer(_ schema: ColorScheme) -> Thema { schema == .dark ? dunkelThema : hellThema }
}
