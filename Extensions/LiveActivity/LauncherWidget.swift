import AppIntents
import SwiftUI
import WidgetKit

/// Widget della schermata Home: i social attivi, che si aprono direttamente in Lume.
/// L'app scrive i social in `SharedPrefs` (App Group) e ricarica le timeline quando cambiano.
struct LauncherWidget: Widget {
    /// Lo stesso identificativo lo cerca l'onboarding con `WidgetCenter.getCurrentConfigurations`.
    static let kind = "LumeLauncher"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: LauncherProvider()) { entry in
            LauncherWidgetView(entry: entry)
                .containerBackground(for: .widget) { LauncherBackground() }
        }
        .configurationDisplayName("Lume")
        .description("I tuoi social a un tocco, nella versione leggera di Lume.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// MARK: - Dati

struct LauncherEntry: TimelineEntry {
    let date: Date
    let platforms: [Platform]
}

struct LauncherProvider: TimelineProvider {
    func placeholder(in context: Context) -> LauncherEntry {
        LauncherEntry(date: .now, platforms: Platform.allCases)
    }

    func getSnapshot(in context: Context, completion: @escaping (LauncherEntry) -> Void) {
        let platforms = Self.current
        // Nella galleria dei widget, meglio mostrare tutti i social che un widget vuoto.
        completion(LauncherEntry(date: .now,
                                 platforms: context.isPreview && platforms.isEmpty ? Platform.allCases : platforms))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LauncherEntry>) -> Void) {
        // Cambia solo quando l'app chiama reloadAllTimelines().
        completion(Timeline(entries: [LauncherEntry(date: .now, platforms: Self.current)], policy: .never))
    }

    static var current: [Platform] {
        SharedPrefs.enabledPlatforms.compactMap(Platform.init(rawValue:))
    }
}

enum LauncherLink {
    static func open(_ platform: Platform) -> URL { URL(string: "lume://open/\(platform.rawValue)")! }
    static let paste = URL(string: "lume://paste")!
}

// MARK: - Aspetto

/// Fondo scuro e caldo, con un alone ambra in alto: uguale in tema chiaro e scuro.
private struct LauncherBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x2A2118), Color(hex: 0x14110E)],
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Color(hex: 0xFFB547).opacity(0.22), .clear],
                           center: .init(x: 0.15, y: 0), startRadius: 0, endRadius: 220)
        }
    }
}

private enum LauncherColor {
    static let amber = Color(hex: 0xFFB547)
    static let text = Color(hex: 0xF6F1EA)
    static let secondary = Color(hex: 0xF6F1EA).opacity(0.62)
    static let pill = Color.white.opacity(0.12)
}

struct LauncherWidgetView: View {
    let entry: LauncherEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        if entry.platforms.isEmpty {
            empty
        } else {
            switch family {
            case .systemSmall: small
            case .systemMedium: medium
            default: large
            }
        }
    }

    // 2×2, solo icone.
    private var small: some View {
        let shown = Array(entry.platforms.prefix(4))
        let rows = stride(from: 0, to: shown.count, by: 2).map { Array(shown[$0..<min($0 + 2, shown.count)]) }
        return VStack(spacing: 12) {
            ForEach(rows.indices, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(rows[row]) { platform in
                        smallIcon(platform)
                            .accessibilityLabel("\(platform.title), in Lume")
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Su iOS 17 il widget piccolo ha un solo punto da toccare: apre il primo social.
        .widgetURL(shown.first.map(LauncherLink.open))
    }

    /// Nel widget piccolo `Link` non funziona (tutto il widget è un solo tocco):
    /// da iOS 18 ogni icona diventa un pulsante interattivo che apre il suo link.
    @ViewBuilder
    private func smallIcon(_ platform: Platform) -> some View {
        if #available(iOS 18.0, *) {
            Button(intent: OpenURLIntent(LauncherLink.open(platform))) {
                WidgetGlyph(platform: platform, size: 54)
            }
            .buttonStyle(.plain)
        } else {
            WidgetGlyph(platform: platform, size: 54)
        }
    }

    // Titolo e "Incolla un link" in alto, fino a 6 social con il nome.
    private var medium: some View {
        VStack(spacing: 0) {
            HStack {
                title(size: 15)
                Spacer(minLength: 8)
                pastePill(compact: true)
            }
            Spacer(minLength: 6)
            HStack(alignment: .top, spacing: 4) {
                ForEach(entry.platforms.prefix(6)) { platform in
                    tile(platform, size: entry.platforms.count > 4 ? 42 : 48)
                        .frame(maxWidth: .infinity)
                }
            }
            Spacer(minLength: 0)
        }
    }

    // Titolo, griglia a 3 colonne con i nomi, pillola "Incolla un link".
    private var large: some View {
        VStack(alignment: .leading, spacing: 0) {
            title(size: 22)
            Spacer(minLength: 10)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 16) {
                ForEach(entry.platforms.prefix(6)) { platform in
                    tile(platform, size: 62)
                }
            }
            Spacer(minLength: 10)
            pastePill(compact: false)
        }
    }

    private var empty: some View {
        VStack(spacing: 8) {
            title(size: 17)
            Text("Scegli i tuoi social in Lume")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(LauncherColor.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func title(size: CGFloat) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "leaf.fill")
                .font(.system(size: size * 0.8, weight: .semibold))
                .foregroundStyle(LauncherColor.amber)
                .widgetAccentable()
            Text("Lume")
                .font(.system(size: size, weight: .bold, design: .rounded))
                .foregroundStyle(LauncherColor.text)
        }
        .accessibilityElement(children: .combine)
    }

    private func tile(_ platform: Platform, size: CGFloat) -> some View {
        Link(destination: LauncherLink.open(platform)) {
            VStack(spacing: 5) {
                WidgetGlyph(platform: platform, size: size)
                Text(platform.title)
                    .font(.system(size: size > 50 ? 12 : 10.5, weight: .medium))
                    .foregroundStyle(LauncherColor.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .accessibilityLabel("\(platform.title), in Lume")
    }

    private func pastePill(compact: Bool) -> some View {
        Link(destination: LauncherLink.paste) {
            HStack(spacing: 6) {
                Image(systemName: "link")
                    .font(.system(size: compact ? 11 : 14, weight: .bold))
                    .foregroundStyle(LauncherColor.amber)
                    .widgetAccentable()
                Text(compact ? "Incolla link" : "Incolla un link")
                    .font(.system(size: compact ? 12 : 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(LauncherColor.text)
                    .lineLimit(1)
            }
            .padding(.horizontal, compact ? 10 : 16)
            .frame(maxWidth: compact ? nil : .infinity, minHeight: compact ? 26 : 44)
            .background(LauncherColor.pill, in: Capsule())
        }
    }
}

/// Simbolo del social. A colori: la tessera di Lume; in Home colorata o tinta (iOS 18):
/// una tessera tenue con il simbolo che prende il colore scelto dall'utente.
private struct WidgetGlyph: View {
    let platform: Platform
    let size: CGFloat

    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        if renderingMode == .fullColor {
            PlatformGlyph(platform: platform, size: size)
                .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
        } else {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(Color.white.opacity(0.14))
                .frame(width: size, height: size)
                .overlay { symbol.widgetAccentable() }
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private var symbol: some View {
        switch platform.glyph {
        case .symbol(let name):
            Image(systemName: name)
                .font(.system(size: size * 0.44, weight: .semibold))
        case .text(let text):
            Text(text)
                .font(.system(size: size * 0.46, weight: .heavy, design: .rounded))
        }
    }
}

#Preview(as: .systemLarge) {
    LauncherWidget()
} timeline: {
    LauncherEntry(date: .now, platforms: Platform.allCases)
}
