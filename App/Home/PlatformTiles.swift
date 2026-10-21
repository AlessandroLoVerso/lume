import SwiftUI

// MARK: - Tessera di un social

/// Tessera arrotondata: simbolo, nome, minuti di oggi e (con più account) l'account attivo.
struct HomePlatformTile: View {
    let platform: Platform
    let seconds: Double
    @ObservedObject var accounts: AccountStore
    var onManageAccounts: () -> Void
    var onShowHidden: () -> Void
    var onOpenSettings: () -> Void

    var body: some View {
        let multiple = accounts.hasMultipleAccounts(platform)
        let active = accounts.activeAccount(for: platform)

        Button {
            SocialPresenter.shared.open(platform)
        } label: {
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                HStack(alignment: .top) {
                    PlatformGlyph(platform: platform, size: 42)
                    Spacer(minLength: 0)
                    if platform.isExperimental {
                        Text("Beta")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.accent)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Theme.accentSoft, in: Capsule())
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(platform.title)
                        .font(.lumeHeadline)
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                    HStack(spacing: 4) {
                        Text(seconds >= 60 ? DurationText.short(seconds) : "Non ancora oggi")
                            .foregroundStyle(seconds >= 60 ? Theme.textSecondary : Theme.textTertiary)
                            .contentTransition(.numericText())
                        if multiple {
                            Text("·").foregroundStyle(Theme.textTertiary)
                            Text(active.name)
                                .foregroundStyle(platform.brandColor)
                        }
                    }
                    .font(.system(size: 13, weight: .medium, design: .rounded).monospacedDigit())
                    .lineLimit(1)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Theme.border, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.035), radius: 8, y: 3)
            .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(PressableStyle())
        .contextMenu { menu(active: active) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(platform.title)
        .accessibilityValue((seconds >= 60 ? "\(HomeText.spokenDuration(seconds)) oggi" : "non ancora usato oggi")
                            + (multiple ? ", account \(active.name)" : ""))
        .accessibilityHint("Apre \(platform.title) in Lume")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { SocialPresenter.shared.open(platform) }
        .accessibilityAction(named: "Account") { onManageAccounts() }
        .accessibilityAction(named: "Cosa nasconde Lume") { onShowHidden() }
        .accessibilityAction(named: "Impostazioni di \(platform.title)") { onOpenSettings() }
    }

    @ViewBuilder
    private func menu(active: SocialAccount) -> some View {
        Button {
            SocialPresenter.shared.open(platform)
        } label: {
            Label("Apri", systemImage: "arrow.up.forward.app")
        }

        Menu {
            ForEach(accounts.accounts(for: platform)) { account in
                Button {
                    Haptics.selection()
                    accounts.setActive(account, for: platform)
                } label: {
                    if account == active {
                        Label(account.name, systemImage: "checkmark")
                    } else {
                        Text(account.name)
                    }
                }
            }
            Divider()
            Button {
                onManageAccounts()
            } label: {
                Label("Gestisci account…", systemImage: "person.2")
            }
        } label: {
            Label("Account: \(active.name)", systemImage: "person.crop.circle")
        }

        Divider()

        Button {
            onShowHidden()
        } label: {
            Label("Cosa nasconde Lume", systemImage: "eye.slash")
        }
        Button {
            onOpenSettings()
        } label: {
            Label("Impostazioni di \(platform.title)", systemImage: "slider.horizontal.3")
        }
    }
}

// MARK: - Aggiungi un social

/// Ultima tessera della griglia: aggiunge uno dei social non ancora attivi.
struct HomeAddPlatformTile: View {
    let available: [Platform]
    let reduceMotion: Bool

    var body: some View {
        Menu {
            ForEach(available) { platform in
                Button {
                    Haptics.success()
                    withAnimation(reduceMotion ? nil : Theme.spring) { AppPrefs.shared.setEnabled(platform, true) }
                } label: {
                    Text(platform.title)
                }
            }
        } label: {
            VStack(spacing: Theme.Spacing.s) {
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 42, height: 42)
                    .background(Theme.accentSoft, in: Circle())
                Text("Aggiungi")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textSecondary)
            }
            .frame(maxWidth: .infinity, minHeight: 120)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Theme.border, style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
            )
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .accessibilityLabel("Aggiungi un social")
    }
}

// MARK: - Cosa nasconde Lume

/// Cosa Lume nasconde sempre in un social, e cosa lascia.
struct HiddenContentSheet: View {
    let platform: Platform
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            HStack(spacing: Theme.Spacing.m) {
                PlatformGlyph(platform: platform, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Cosa nasconde Lume")
                        .font(.lumeHeadline)
                        .foregroundStyle(Theme.textPrimary)
                    Text("Su \(platform.title), senza dover attivare niente")
                        .font(.lumeCaption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }

            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                row(symbol: "eye.slash.fill", color: Theme.accent, title: "Nascosti", text: platform.hides)
                Divider().overlay(Theme.border)
                row(symbol: "checkmark.circle.fill", color: Theme.success, title: "Restano", text: platform.keeps)
            }
            .lumeCard(padding: 16)

            Text("Altri filtri si scelgono nelle impostazioni del social.")
                .font(.lumeCaption)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)

            Button("Ho capito") { dismiss() }
                .buttonStyle(PrimaryButtonStyle())
        }
        .padding(Theme.Spacing.xl)
    }

    private func row(symbol: String, color: Color, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: Theme.Spacing.m) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textSecondary)
                Text(text)
                    .font(.lumeBody)
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Nessun social

struct HomeEmptyPlatforms: View {
    let reduceMotion: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            SectionLabel("I tuoi social")
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("Nessun social attivo")
                        .font(.lumeTitle)
                        .foregroundStyle(Theme.textPrimary)
                    Text("Scegli quali aprire in Lume: puoi cambiarli quando vuoi.")
                        .font(.lumeBody)
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: Theme.Spacing.m),
                                    GridItem(.flexible(), spacing: Theme.Spacing.m)],
                          spacing: Theme.Spacing.m) {
                    ForEach(Platform.allCases) { platform in
                        Button {
                            Haptics.success()
                            withAnimation(reduceMotion ? nil : Theme.spring) {
                                AppPrefs.shared.setEnabled(platform, true)
                            }
                        } label: {
                            HStack(spacing: Theme.Spacing.s) {
                                PlatformGlyph(platform: platform, size: 32)
                                Text(platform.title)
                                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Theme.textPrimary)
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                                Image(systemName: "plus.circle.fill")
                                    .foregroundStyle(Theme.accent)
                            }
                            .padding(10)
                            .background(Theme.surfaceRaised,
                                        in: RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
                        }
                        .buttonStyle(PressableStyle())
                        .accessibilityLabel("Aggiungi \(platform.title)")
                    }
                }
            }
            .lumeCard(padding: 18)
        }
    }
}
