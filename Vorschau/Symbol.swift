import SwiftUI
import AppKit

// Erzeugt das App-Icon (1024 × 1024 PNG): dunkle Kachel mit punktierter Weltkarte und Angreifer-Punkten.
// Das Icon steht in der Widget-Galerie links neben dem Namen der App.
// Aufruf: build/symbol <Ausgabe.png>

/// Erfundene, gleichmäßig über das Land verteilte Punkte (fester Startwert, damit das Icon reproduzierbar bleibt).
private func iconLage() -> Weltlage {
    var zufall: UInt64 = 7
    func naechste() -> Double {
        zufall = zufall &* 6364136223846793005 &+ 1442695040888963407
        return Double(zufall >> 33) / Double(1 << 31)
    }
    var punkte: [Ortspunkt] = []
    let zellen = LandRaster.zellen
    for _ in 0..<46 {
        let (i, j) = zellen[Int(naechste() * Double(zellen.count)) % zellen.count]
        let x = LandRaster.schritt / 2 + Double(i) * LandRaster.schritt
        let y = Kartenmass.top + LandRaster.schritt / 2 + Double(j) * LandRaster.schritt
        let lon = x / Kartenmass.vw * 360 - 180
        let lat = Kartenmass.latMax - (y - Kartenmass.top) / Kartenmass.maph * Kartenmass.span
        let typ = [0, 0, 3, 3, 3, 4, 1, 5][Int(naechste() * 8) % 8]
        punkte.append(Ortspunkt(lon: lon, breite: lat, typ: typ, anzahl: 1 + Int(naechste() * 6)))
    }
    return Weltlage(stand: 0, gesamt: 0, typen: [], laender: [], punkte: punkte, heimat: [10.0, 51.2])
}

struct SymbolBild: View {
    var body: some View {
        let p = Palette.dunkel
        ZStack {
            // Kachel im macOS-Stil: 824 pt in einem 1024-pt-Feld, Rand für den Schatten
            RoundedRectangle(cornerRadius: 186, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0x1b2347), Color(hex: 0x080b17)], startPoint: .top, endPoint: .bottom))
                .frame(width: 824, height: 824)
                .shadow(color: .black.opacity(0.45), radius: 18, y: 12)
            // zarter Lichtschein hinter der Karte
            RadialGradient(colors: [Color(hex: 0x8b9cff).opacity(0.22), .clear], center: .center, startRadius: 0, endRadius: 380)
                .frame(width: 824, height: 824)
                .clipShape(RoundedRectangle(cornerRadius: 186, style: .continuous))
            // Karte: Fläche 2:1, die untere Hälfte des Bandes (leer) nach oben versetzt, damit die Karte mittig sitzt
            KartenCanvas(lage: iconLage(), p: p, punktSkala: 1.7, landSkala: 2.7, landDeckkraft: 0.85, beschriftung: false)
                .frame(width: 720, height: 360)
                .offset(y: 34)   // Kartenband liegt in der oberen Flächenhälfte, so sitzt die Karte optisch mittig
        }
        .frame(width: 1024, height: 1024)
    }
}

@main
struct SymbolTool {
    @MainActor
    static func main() throws {
        let args = CommandLine.arguments
        guard args.count >= 2 else { print("Aufruf: symbol <Ausgabe.png>"); exit(2) }
        let renderer = ImageRenderer(content: SymbolBild())
        renderer.scale = 1
        guard let bild = renderer.cgImage,
              let png = NSBitmapImageRep(cgImage: bild).representation(using: .png, properties: [:]) else {
            print("Rendern fehlgeschlagen"); exit(1)
        }
        try png.write(to: URL(fileURLWithPath: args[1]))
        print("geschrieben: \(args[1]) (\(bild.width) × \(bild.height))")
    }
}
