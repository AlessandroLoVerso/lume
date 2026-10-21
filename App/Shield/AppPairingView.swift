import SwiftUI
import FamilyControls
import ManagedSettings

/// "Collega le tue app": per ogni app scelta in Screen Time, il social che Lume deve aprire.
/// Usata dall'onboarding e dalla scheda Blocco. È una colonna di schede (niente List):
/// funziona dentro una ScrollView.
struct AppPairingView: View {
    /// Le app da abbinare. nil: quelle scelte in Screen Time (`Shield.selection`).
    var tokens: Set<ApplicationToken>? = nil
    /// Mostra la riga che spiega a cosa serve.
    var showsExplanation = true
    /// Chiamata dopo ogni abbinamento cambiato.
    var onChange: (() -> Void)? = nil

    @State private var storedTokens: Set<ApplicationToken> = Shield.selection.applicationTokens
    @State private var choices: [ApplicationToken: Platform] = [:]

    init(tokens: Set<ApplicationToken>? = nil,
         showsExplanation: Bool = true,
         onChange: (() -> Void)? = nil) {
        self.tokens = tokens
        self.showsExplanation = showsExplanation
        self.onChange = onChange
    }

    private var currentTokens: Set<ApplicationToken> { tokens ?? storedTokens }

    /// Ordine stabile: i token non hanno un ordine proprio.
    private var ordered: [ApplicationToken] {
        currentTokens.sorted { Self.sortKey($0) < Self.sortKey($1) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            if showsExplanation {
                Text("Dimmi quale app è quale: quando la apri per abitudine, Lume accende il social giusto.")
                    .font(.lumeCaption)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if currentTokens.isEmpty {
                emptyState
            } else {
                ForEach(ordered, id: \.self) { token in
                    row(for: token)
                }
            }
        }
        .onAppear(perform: load)
        .onChange(of: currentTokens) { _, _ in load() }
    }

    // MARK: - Righe

    private func row(for token: ApplicationToken) -> some View {
        HStack(spacing: Theme.Spacing.m) {
            Label(token)
                .labelStyle(PairingAppLabelStyle())
                .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "arrow.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.textTertiary)
                .accessibilityHidden(true)

            Menu {
                Picker("Social", selection: binding(for: token)) {
                    Text("Nessuno").tag(Platform?.none)
                    ForEach(Platform.allCases) { platform in
                        Label(platform.title, systemImage: platform.tabSymbol).tag(Platform?.some(platform))
                    }
                }
            } label: {
                choiceLabel(choices[token])
            }
            .accessibilityLabel("Social collegato")
            .accessibilityValue(choices[token]?.title ?? "Nessuno")
        }
        .lumeCard(padding: 14)
    }

    @ViewBuilder
    private func choiceLabel(_ platform: Platform?) -> some View {
        HStack(spacing: Theme.Spacing.s) {
            if let platform {
                PlatformGlyph(platform: platform, size: 26)
                Text(platform.title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
            } else {
                Text("Scegli")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.accent)
            }
            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.textTertiary)
        }
        .padding(.leading, platform == nil ? 12 : 4)
        .padding(.trailing, 10)
        .padding(.vertical, 4)
        .frame(minHeight: 36)
        .background(platform == nil ? Theme.accentSoft : Theme.surfaceRaised, in: Capsule())
        .contentShape(Capsule())
    }

    private var emptyState: some View {
        HStack(spacing: Theme.Spacing.m) {
            Image(systemName: "app.dashed")
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
                .frame(width: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text("Nessuna app scelta")
                    .font(.lumeHeadline)
                    .foregroundStyle(Theme.textPrimary)
                Text("Scegli prima le app da bloccare: compariranno qui, pronte da collegare al loro social.")
                    .font(.lumeCaption)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .lumeCard()
    }

    // MARK: - Stato

    private func binding(for token: ApplicationToken) -> Binding<Platform?> {
        Binding(
            get: { choices[token] },
            set: { platform in
                choices[token] = platform
                AppPairing.set(platform?.rawValue, for: token)
                Haptics.selection()
                onChange?()
            }
        )
    }

    private func load() {
        if tokens == nil { storedTokens = Shield.selection.applicationTokens }
        var map: [ApplicationToken: Platform] = [:]
        for token in currentTokens {
            if let id = AppPairing.platformID(for: token), let platform = Platform(rawValue: id) {
                map[token] = platform
            }
        }
        choices = map
    }

    private static func sortKey(_ token: ApplicationToken) -> String {
        (try? JSONEncoder().encode(token))?.base64EncodedString() ?? ""
    }
}

/// Icona vera dell'app (da Screen Time) e nome, ben allineati.
private struct PairingAppLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Theme.Spacing.m) {
            // L'icona la disegna Screen Time (già arrotondata): niente ritagli.
            configuration.icon
                .frame(minWidth: 32, minHeight: 32)
            configuration.title
                .font(.lumeBody.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
        }
    }
}
