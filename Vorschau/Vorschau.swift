import SwiftUI
import AppKit

// Kommandozeilen-Vorschau: rendert die Widget-Ansichten in drei Größen und zwei Farbschemata als PNG.
// Aufruf: build/vorschau <weltlage.json | beispiel> <Ausgabeordner>

@main
struct Vorschau {
    @MainActor
    static func main() throws {
        let args = CommandLine.arguments
        guard args.count >= 3 else {
            print("Aufruf: vorschau <weltlage.json | beispiel> <Ausgabeordner>")
            exit(2)
        }
        let lage: Weltlage = args[1] == "beispiel"
            ? .beispiel
            : try JSONDecoder().decode(Weltlage.self, from: Data(contentsOf: URL(fileURLWithPath: args[1])))
        let ordner = URL(fileURLWithPath: args[2], isDirectory: true)
        try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)

        let formen: [(String, Groesse, CGSize)] = [
            ("mittel", .mittel, CGSize(width: 329, height: 155)),
            ("gross", .gross, CGSize(width: 329, height: 345)),
            ("extragross", .extraGross, CGSize(width: 690, height: 345)),
        ]
        for (schemaName, schema) in [("dunkel", ColorScheme.dark), ("hell", ColorScheme.light)] {
            for (name, groesse, groessePt) in formen {
                let p = Palette.fuer(schema)
                let ansicht = LageAnsicht(lage: lage, offline: false, groesse: groesse)
                    .environment(\.colorScheme, schema)
                    .frame(width: groessePt.width, height: groessePt.height)
                    .background(p.hintergrund)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                let renderer = ImageRenderer(content: ansicht)
                renderer.scale = 2
                guard let bild = renderer.cgImage,
                      let png = NSBitmapImageRep(cgImage: bild).representation(using: .png, properties: [:]) else {
                    print("Rendern fehlgeschlagen: \(name) \(schemaName)")
                    continue
                }
                let datei = ordner.appendingPathComponent("\(name)-\(schemaName).png")
                try png.write(to: datei)
                print("geschrieben: \(datei.lastPathComponent)")
            }
        }
    }
}
