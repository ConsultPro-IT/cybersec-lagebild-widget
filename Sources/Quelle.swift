import Foundation

/// Holt die Weltlage vom Lagebild und merkt sich den letzten guten Stand im eigenen Container des Widgets.
/// Die Adresse des Lagebilds steht in konfiguration.local (LAGEBILD_URL) und kommt über build/Konfiguration.swift hinein.
enum Quelle {
    static let adresse = Konfiguration.lagebildURL.appendingPathComponent("api/weltlage")

    static func holen() async throws -> (Weltlage, Data) {
        var anfrage = URLRequest(url: adresse)
        anfrage.timeoutInterval = 8
        anfrage.cachePolicy = .reloadIgnoringLocalCacheData
        let (daten, antwort) = try await URLSession.shared.data(for: anfrage)
        guard let h = antwort as? HTTPURLResponse, h.statusCode == 200 else { throw URLError(.badServerResponse) }
        return (try JSONDecoder().decode(Weltlage.self, from: daten), daten)
    }

    private static var cacheDatei: URL? {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?.appendingPathComponent("weltlage.json")
    }

    static func merken(_ daten: Data) {
        guard let f = cacheDatei else { return }
        try? FileManager.default.createDirectory(at: f.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? daten.write(to: f, options: .atomic)
    }

    static func gemerkt() -> Weltlage? {
        guard let f = cacheDatei, let d = try? Data(contentsOf: f) else { return nil }
        return try? JSONDecoder().decode(Weltlage.self, from: d)
    }
}
