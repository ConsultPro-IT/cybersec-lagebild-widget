import WidgetKit
import SwiftUI

struct LageEintrag: TimelineEntry {
    let date: Date
    let lage: Weltlage?
    let offline: Bool
}

struct LageProvider: TimelineProvider {
    func placeholder(in context: Context) -> LageEintrag {
        LageEintrag(date: Date(), lage: .beispiel, offline: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (LageEintrag) -> Void) {
        if context.isPreview { completion(placeholder(in: context)); return }
        Task { completion(await laden()) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LageEintrag>) -> Void) {
        Task {
            let eintrag = await laden()
            // Das Lagebild rechnet stündlich neu; alle 20 Minuten nachsehen reicht. Das System taktet ohnehin selbst.
            completion(Timeline(entries: [eintrag], policy: .after(Date().addingTimeInterval(20 * 60))))
        }
    }

    private func laden() async -> LageEintrag {
        do {
            let (lage, daten) = try await Quelle.holen()
            Quelle.merken(daten)
            return LageEintrag(date: Date(), lage: lage, offline: false)
        } catch {
            return LageEintrag(date: Date(), lage: Quelle.gemerkt(), offline: true)
        }
    }
}

struct LageWidgetInhalt: View {
    @Environment(\.widgetFamily) private var familie
    let eintrag: LageEintrag

    private var groesse: Groesse {
        switch familie {
        case .systemExtraLarge: return .extraGross
        case .systemLarge: return .gross
        default: return .mittel
        }
    }

    var body: some View {
        LageAnsicht(lage: eintrag.lage, offline: eintrag.offline, groesse: groesse)
            .widgetURL(Bereich.angriffe.url)   // Klick öffnet das Fenster der App im Bereich „Angriffe“
    }
}

struct Flaeche: View {
    @Environment(\.colorScheme) private var schema
    var body: some View { Palette.fuer(schema).hintergrund }
}

@main
struct LagebildWelt: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LagebildWelt", provider: LageProvider()) { eintrag in
            LageWidgetInhalt(eintrag: eintrag)
                .containerBackground(for: .widget) { Flaeche() }
        }
        .configurationDisplayName("CyberSec-Lagebild")
        .description("Angriffe auf Ihr Netz, weltweit: Angreifer-Adressen der letzten Stunde aus dem Lagebild, mit Weltkarte, Angriffsarten und Herkunft.")
        .supportedFamilies([.systemMedium, .systemLarge, .systemExtraLarge])
        .contentMarginsDisabled()
    }
}
