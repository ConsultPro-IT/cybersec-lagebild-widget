import Foundation

/// Die Bereiche des Fensters „CyberSec-Lagebild“. Das Widget springt über die Adresse
/// `cybersec-lagebild://<bereich>` direkt in den passenden Bereich (die App ist dafür als URL-Schema angemeldet).
enum Bereich: String, CaseIterable, Identifiable {
    case uebersicht, angriffe, schwachstellen, netz, systeme, angriffsflaeche

    var id: String { rawValue }

    static let schema = "cybersec-lagebild"

    var url: URL { URL(string: "\(Bereich.schema)://\(rawValue)")! }

    var titel: String {
        switch self {
        case .uebersicht: return "Übersicht"
        case .angriffe: return "Angriffe"
        case .schwachstellen: return "Schwachstellen"
        case .netz: return "Netz"
        case .systeme: return "Systeme"
        case .angriffsflaeche: return "Angriffsfläche"
        }
    }

    var untertitel: String {
        switch self {
        case .uebersicht: return "Gesamturteil und was jetzt Aufmerksamkeit braucht"
        case .angriffe: return "Wer von draußen anklopft, in der letzten Stunde"
        case .schwachstellen: return "Befunde des Wächters und Meldungen für Ihre Geräte"
        case .netz: return "Geräte im Heimnetz und der Internetanschluss"
        case .systeme: return "Rechner, ihre Prüfungen und was auffällt"
        case .angriffsflaeche: return "Was erreicht ein Angreifer von wo aus?"
        }
    }

    /// SF-Symbol der Seitenleiste
    var symbol: String {
        switch self {
        case .uebersicht: return "shield.lefthalf.filled"
        case .angriffe: return "globe.europe.africa"
        case .schwachstellen: return "ladybug"
        case .netz: return "network"
        case .systeme: return "server.rack"
        case .angriffsflaeche: return "scope"
        }
    }

    /// Liest `cybersec-lagebild://angriffe` (auch `cybersec-lagebild:///angriffe`).
    static func aus(url: URL) -> Bereich? {
        guard url.scheme?.lowercased() == schema else { return nil }
        let name = url.host ?? url.pathComponents.dropFirst().first ?? ""
        return Bereich(rawValue: name.lowercased())
    }
}
