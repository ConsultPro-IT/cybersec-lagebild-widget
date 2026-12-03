import SwiftUI
import AppKit

// Host-App „CyberSec-Lagebild“. macOS-Widgets brauchen eine App als Hülle; diese App ist zugleich das Fenster, das sich beim Klick
// auf das Widget öffnet: Seitenleiste mit sechs Bereichen (Übersicht, Angriffe, Schwachstellen, Netz, Systeme, Angriffsfläche).
// Das Widget ruft `cybersec-lagebild://<bereich>` auf, die App springt dann direkt in den Bereich.

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Schließt man das Fenster, beendet sich die App (kein Dock-Symbol, das dauerhaft zurückbleibt). Das Widget startet sie beim nächsten Klick neu.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

/// Selbsttest für die Kommandozeile: `LagebildWelt --selbsttest <bild.png> [--bereich <name>]` holt die echten Daten vom Lagebild,
/// meldet, was angekommen ist, zeichnet den Bereich in ein PNG und beendet die App. Prüft Abruf und Anzeige ohne Bildschirmaufnahme-Recht.
@MainActor
func selbsttest(speicher: Speicher, nav: Navigation, ziel: String) async {
    let args = CommandLine.arguments
    if let i = args.firstIndex(of: "--bereich"), args.count > i + 1, let b = Bereich(rawValue: args[i + 1]) { nav.bereich = b }
    await speicher.aktualisieren()
    let d = speicher.daten
    print("Selbsttest: Fehler=\(speicher.fehler ?? "keiner"); Urteil=\(d.lage?.lage?.titel ?? "-"); Befunde=\(d.waechter?.befunde?.count ?? 0); "
          + "Geräte der Angriffsfläche=\(d.flaeche?.geraete?.count ?? 0); Meldungen=\(d.fluss?.ereignisse?.count ?? 0); Angriffe=\(d.welt?.gesamt ?? 0)")
    let wurzel = Hauptfenster(speicher: speicher, nav: nav, scrollen: false).frame(width: 1180).frame(minHeight: 780)
    let renderer = ImageRenderer(content: wurzel)
    renderer.scale = 1
    if let bild = renderer.cgImage, let png = NSBitmapImageRep(cgImage: bild).representation(using: .png, properties: [:]) {
        try? png.write(to: URL(fileURLWithPath: ziel))
        print("Bild geschrieben: \(ziel) (\(bild.width) × \(bild.height))")
    } else {
        print("Bild konnte nicht gezeichnet werden")
    }
    exit(0)
}

@main
struct CyberSecLagebildApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var speicher = Speicher()
    @StateObject private var nav = Navigation()

    var body: some Scene {
        // `Window` statt `WindowGroup`: es gibt genau ein Fenster, ein weiterer Widget-Klick springt darin nur in den Bereich.
        Window("CyberSec-Lagebild", id: "haupt") {
            Hauptfenster(speicher: speicher, nav: nav)
                .frame(minWidth: 980, minHeight: 620)
                .onOpenURL { url in
                    nav.oeffne(url)
                    NSApp.activate(ignoringOtherApps: true)
                }
                .task {
                    let args = CommandLine.arguments
                    if let i = args.firstIndex(of: "--selbsttest"), args.count > i + 1 {
                        await selbsttest(speicher: speicher, nav: nav, ziel: args[i + 1])
                    } else {
                        speicher.starten()
                    }
                }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1200, height: 800)
        .commands {
            CommandGroup(after: .sidebar) {
                ForEach(Array(Bereich.allCases.enumerated()), id: \.element) { i, b in
                    Button(b.titel) { nav.bereich = b }
                        .keyboardShortcut(KeyEquivalent(Character("\(i + 1)")), modifiers: .command)
                }
                Divider()
                Button("Aktualisieren") { Task { await speicher.aktualisieren() } }
                    .keyboardShortcut("r", modifiers: .command)
            }
        }
    }
}
