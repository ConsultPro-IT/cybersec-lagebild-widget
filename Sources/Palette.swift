import SwiftUI

// Farben aus kopf.css des Lagebilds (--wl-0 bis --wl-5, --text, --text-2, --text-3).

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xff) / 255,
                  green: Double((hex >> 8) & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255,
                  opacity: 1)
    }
}

struct Palette {
    let typ: [Color]
    let land: Color
    let text: Color
    let text2: Color
    let text3: Color
    let hintergrund: Color
    let warn: Color

    func typFarbe(_ i: Int) -> Color { typ.indices.contains(i) ? typ[i] : typ[5] }

    static let dunkel = Palette(
        typ: [0x8b9cff, 0xfbbf24, 0xf472b6, 0x5eead4, 0xc084fc, 0x94a3b8].map(Color.init(hex:)),
        land: Color(hex: 0x7b869b), text: Color(hex: 0xeef1f8), text2: Color(hex: 0xa9b2c6), text3: Color(hex: 0x7b869b),
        hintergrund: Color(hex: 0x0e1321), warn: Color(hex: 0xfbbf24))

    static let hell = Palette(
        typ: [0x4a56d0, 0xb45309, 0xbe185d, 0x0d8a7e, 0x7e22ce, 0x64748b].map(Color.init(hex:)),
        land: Color(hex: 0x5f6d84), text: Color(hex: 0x0f172a), text2: Color(hex: 0x46546b), text3: Color(hex: 0x5f6d84),
        hintergrund: Color(hex: 0xf3f5fa), warn: Color(hex: 0xb45309))

    static func fuer(_ schema: ColorScheme) -> Palette { schema == .dark ? .dunkel : .hell }
}
