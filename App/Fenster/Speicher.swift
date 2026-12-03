import Foundation
import SwiftUI

/// Holt die Daten des Lagebilds und hält sie aktuell, solange das Fenster offen ist (alle 60 Sekunden).
/// Schlägt ein Abruf fehl, bleibt der letzte gute Stand des jeweiligen Teils stehen und das Fenster zeigt eine Meldung.
@MainActor
final class Speicher: ObservableObject {
    /// Adresse des Lagebilds aus konfiguration.local
    nonisolated static let standardBasis = Konfiguration.lagebildURL
    nonisolated static let takt: UInt64 = 60 * 1_000_000_000

    @Published private(set) var daten: Daten
    @Published private(set) var fehler: String?
    @Published private(set) var letzterErfolg: Date?
    @Published private(set) var laeuft = false

    let basis: URL
    private var schleife: Task<Void, Never>?

    init(basis: URL = Speicher.standardBasis, vorgabe: Daten = Daten(), stand: Date? = nil) {
        self.basis = basis
        self.daten = vorgabe
        self.letzterErfolg = stand
    }

    func starten() {
        guard schleife == nil else { return }
        schleife = Task { [weak self] in
            while !Task.isCancelled {
                await self?.aktualisieren()
                try? await Task.sleep(nanoseconds: Speicher.takt)
            }
        }
    }

    func stoppen() {
        schleife?.cancel()
        schleife = nil
    }

    func aktualisieren() async {
        guard !laeuft else { return }
        laeuft = true
        defer { laeuft = false }

        let basis = self.basis
        async let v = Abruf.hole(LageView.self, "api/view", basis)
        async let w = Abruf.hole(Waechter.self, "api/guard", basis)
        async let f = Abruf.hole(Angriffsflaeche.self, "api/exposure", basis)
        async let m = Abruf.hole(Meldefluss.self, "api/fluss", basis)
        async let l = Abruf.holeWelt(basis)
        let (rv, rw, rf, rm, rl) = await (v, w, f, m, l)

        var neu = daten
        var fehlschlaege = 0
        var ersterFehler: String?
        func uebernehmen<T>(_ r: Result<T, Error>, _ ziel: inout T?) {
            switch r {
            case .success(let x): ziel = x
            case .failure(let e): fehlschlaege += 1; if ersterFehler == nil { ersterFehler = Abruf.text(e) }
            }
        }
        uebernehmen(rv, &neu.lage)
        uebernehmen(rw, &neu.waechter)
        uebernehmen(rf, &neu.flaeche)
        uebernehmen(rm, &neu.fluss)
        uebernehmen(rl, &neu.welt)

        daten = neu
        if case .success = rv { letzterErfolg = Date() }
        if fehlschlaege == 0 {
            fehler = nil
        } else if fehlschlaege == 5 {
            fehler = "Lagebild nicht erreichbar" + (ersterFehler.map { " (\($0))" } ?? "")
        } else {
            fehler = "\(fehlschlaege) von 5 Abrufen beim Lagebild fehlgeschlagen" + (ersterFehler.map { " (\($0))" } ?? "")
        }
    }
}

/// Netzabruf, bewusst außerhalb der Hauptakteure: Entschlüsseln soll die Oberfläche nicht aufhalten.
enum Abruf {
    static func hole<T: Decodable>(_ typ: T.Type, _ pfad: String, _ basis: URL) async -> Result<T, Error> {
        do {
            let daten = try await rohdaten(pfad, basis)
            return .success(try Dekoder.lesen(typ, aus: daten))
        } catch {
            return .failure(error)
        }
    }

    static func holeWelt(_ basis: URL) async -> Result<Weltlage, Error> {
        do {
            let daten = try await rohdaten("api/weltlage", basis)
            return .success(try JSONDecoder().decode(Weltlage.self, from: daten))
        } catch {
            return .failure(error)
        }
    }

    private static func rohdaten(_ pfad: String, _ basis: URL) async throws -> Data {
        var anfrage = URLRequest(url: basis.appendingPathComponent(pfad))
        anfrage.timeoutInterval = 8
        anfrage.cachePolicy = .reloadIgnoringLocalCacheData
        let (daten, antwort) = try await URLSession.shared.data(for: anfrage)
        guard let h = antwort as? HTTPURLResponse, h.statusCode == 200 else { throw URLError(.badServerResponse) }
        return daten
    }

    static func text(_ fehler: Error) -> String {
        if let u = fehler as? URLError {
            switch u.code {
            case .timedOut: return "Zeitüberschreitung"
            case .cannotConnectToHost, .networkConnectionLost: return "Verbindung abgelehnt"
            case .notConnectedToInternet: return "kein Netz"
            case .badServerResponse: return "unerwartete Antwort"
            default: return "Netzfehler \(u.code.rawValue)"
            }
        }
        if fehler is DecodingError { return "Daten nicht lesbar" }
        return "Fehler"
    }
}
