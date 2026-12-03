import SwiftUI
import AppKit

// Zeichnet die Bereiche des Fensters als PNG, ohne die App zu starten und ohne Netz (Daten aus einem Ordner mit JSON-Dateien).
// Aufruf: build/fensterbild <Datenordner> <Ausgabeordner> [bereich] [dunkel|hell]
// Datenordner: view.json, guard.json, exposure.json, fluss.json, weltlage.json (Antworten des Lagebilds).

@main
struct Fensterbild {
    @MainActor
    static func main() {
        let args = CommandLine.arguments
        guard args.count >= 3 else {
            print("Aufruf: fensterbild <Datenordner> <Ausgabeordner> [bereich] [dunkel|hell]")
            exit(2)
        }
        let daten = Dekoder.ausOrdner(URL(fileURLWithPath: args[1]))
        let ausgabe = URL(fileURLWithPath: args[2])
        try? FileManager.default.createDirectory(at: ausgabe, withIntermediateDirectories: true)
        let nur = args.count > 3 ? Bereich(rawValue: args[3]) : nil
        let schemaWahl = args.count > 4 ? args[4] : "beide"
        let speicher = Speicher(vorgabe: daten, stand: Date().addingTimeInterval(-42))

        for b in Bereich.allCases where nur == nil || nur == b {
            for dunkel in [true, false] where schemaWahl == "beide" || (schemaWahl == "dunkel") == dunkel {
                let nav = Navigation()
                nav.bereich = b
                let wurzel = Hauptfenster(speicher: speicher, nav: nav, scrollen: false)
                    .frame(width: 1180)
                    .frame(minHeight: 780)
                    .environment(\.colorScheme, dunkel ? .dark : .light)
                    // Umgebungsvariable PULS_ZEIT=<Sekunden> zeigt die Karten-Animation an einem festen Zeitpunkt (Einzelbild)
                    .environment(\.pulsZeit, Double(ProcessInfo.processInfo.environment["PULS_ZEIT"] ?? ""))
                let renderer = ImageRenderer(content: wurzel)
                renderer.scale = 1
                guard let bild = renderer.cgImage,
                      let png = NSBitmapImageRep(cgImage: bild).representation(using: .png, properties: [:]) else {
                    print("Rendern fehlgeschlagen: \(b.rawValue)")
                    continue
                }
                let name = "\(b.rawValue)-\(dunkel ? "dunkel" : "hell").png"
                try? png.write(to: ausgabe.appendingPathComponent(name))
                print("\(name) (\(bild.width) × \(bild.height))")
            }
        }
    }
}
