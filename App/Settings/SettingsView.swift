import SwiftUI

struct SettingsView: View {
    @ObservedObject private var prefs = AppPrefs.shared

    var body: some View {
        NavigationStack {
            Form {
                socialSection
                helpSection
                aboutSection
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Impostazioni")
        }
    }

    // MARK: - Social

    private var socialSection: some View {
        Section {
            ForEach(Platform.allCases) { platform in
                NavigationLink {
                    PlatformSettingsView(platform: platform)
                } label: {
                    HStack(spacing: Theme.Spacing.m) {
                        PlatformGlyph(platform: platform, size: 32)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(platform.title).font(.lumeBody).foregroundStyle(Theme.textPrimary)
                            Text(status(of: platform)).font(.lumeCaption).foregroundStyle(Theme.textSecondary)
                        }
                    }
                }
                .listRowBackground(Theme.surface)
            }
        } header: {
            Text("I tuoi social")
        } footer: {
            Text("I social attivi compaiono nel carosello della Home e nel widget.")
        }
    }

    private func status(of platform: Platform) -> String {
        prefs.isEnabled(platform) ? "Attivo" : "Spento"
    }

    // MARK: - Aiuto e informazioni

    private var helpSection: some View {
        Section {
            NavigationLink {
                FAQView()
            } label: {
                Label("Domande frequenti", systemImage: "questionmark.circle")
            }
            .listRowBackground(Theme.surface)

            NavigationLink {
                PrivacyView()
            } label: {
                Label("Privacy", systemImage: "hand.raised")
            }
            .listRowBackground(Theme.surface)

            Button {
                prefs.hasOnboarded = false
            } label: {
                Label("Rivedi l'introduzione", systemImage: "sparkles")
            }
            .listRowBackground(Theme.surface)
        } header: {
            Text("Aiuto")
        }
    }

    private var aboutSection: some View {
        Section {
            HStack(spacing: Theme.Spacing.m) {
                LumeLogo(size: 36, animated: false)
                    .frame(width: 52, height: 52)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Lume \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")")
                        .font(.lumeHeadline)
                    Text("Open source. Nessun account, nessun server, nessun tracciamento: i dati restano su questo telefono.")
                        .font(.lumeCaption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .padding(.vertical, 4)
            .listRowBackground(Theme.surface)
        }
    }
}

// MARK: - Impostazioni di un social

struct PlatformSettingsView: View {
    let platform: Platform

    @ObservedObject private var prefs = AppPrefs.shared
    @ObservedObject private var accounts = AccountStore.shared
    @State private var addingAccount = false
    @State private var managingAccounts = false

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                    HStack(spacing: Theme.Spacing.m) {
                        PlatformGlyph(platform: platform, size: 52)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(platform.title).font(.lumeTitle)
                            if platform.isExperimental {
                                Text("Sperimentale").font(.lumeCaption).foregroundStyle(Theme.accent)
                            }
                        }
                    }
                    Label(platform.keeps, systemImage: "checkmark.circle.fill")
                        .foregroundStyle(Theme.success)
                    Label(platform.hides, systemImage: "eye.slash.fill")
                        .foregroundStyle(Theme.textSecondary)
                }
                .font(.lumeCaption)
                .padding(.vertical, 6)
                .listRowBackground(Theme.surface)
            }

            Section {
                Toggle("Attivo in Lume", isOn: Binding(
                    get: { prefs.isEnabled(platform) },
                    set: { on in
                        if !on { WebModelStore.shared.discard(platform) }
                        prefs.setEnabled(platform, on)
                        Haptics.selection()
                    }
                ))
                .listRowBackground(Theme.surface)

            } footer: {
                if platform.isExperimental {
                    Text("\(platform.title) per web è pensato per i computer: sul telefono può non aprirsi.")
                }
            }

            filtersSection

            Section {
                ForEach(accounts.accounts(for: platform)) { account in
                    HStack {
                        Text(account.name)
                        Spacer()
                        if accounts.activeAccount(for: platform) == account {
                            Image(systemName: "checkmark").foregroundStyle(Theme.accent)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        Haptics.selection()
                        accounts.setActive(account, for: platform)
                    }
                    .listRowBackground(Theme.surface)
                }
                Button {
                    addingAccount = true
                } label: {
                    Label("Aggiungi account", systemImage: "person.badge.plus")
                }
                .listRowBackground(Theme.surface)
                if accounts.hasMultipleAccounts(platform) {
                    Button {
                        managingAccounts = true
                    } label: {
                        Label("Rinomina o elimina", systemImage: "person.2")
                    }
                    .listRowBackground(Theme.surface)
                }
            } header: {
                Text("Account")
            } footer: {
                Text("Ogni account ha cookie e accessi suoi. Lume non vede né salva le password.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(platform.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $addingAccount) {
            AddAccountSheet(platform: platform).presentationDetents([.height(320)])
        }
        .sheet(isPresented: $managingAccounts) {
            AccountsView(platform: platform)
        }
    }

    @ViewBuilder
    private var filtersSection: some View {
        let toggles = Self.filters(for: platform)
        if !toggles.isEmpty {
            Section {
                ForEach(toggles, id: \.key) { filter in
                    FilterToggle(platform: platform, filter: filter)
                        .listRowBackground(Theme.surface)
                }
            } header: {
                Text("Filtri")
            } footer: {
                Text("Gli altri filtri di \(platform.title) sono sempre attivi.")
            }
        }
    }

    struct Filter {
        let title: String
        let key: String
        let defaultValue: Bool
    }

    static func filters(for platform: Platform) -> [Filter] {
        switch platform {
        case .instagram:
            return [Filter(title: "Nascondi il feed Home", key: LumeSettings.igHideFeedKey, defaultValue: false)]
        case .youtube:
            return [Filter(title: "Nascondi i consigli in Home", key: LumeSettings.ytHideHomeKey, defaultValue: true),
                    Filter(title: "Audio in background", key: LumeSettings.ytBackgroundAudioKey, defaultValue: true)]
        case .x:
            return [Filter(title: "Solo Seguiti (niente \"Per te\")", key: LumeSettings.xFollowingOnlyKey, defaultValue: true)]
        case .reddit:
            return [Filter(title: "Nascondi Popolari e r/all", key: LumeSettings.redditHidePopularKey, defaultValue: true)]
        case .facebook:
            return [Filter(title: "Nascondi il feed Home", key: LumeSettings.fbHideFeedKey, defaultValue: false)]
        case .snapchat:
            return []
        }
    }
}

/// Interruttore di un filtro: salva e fa ricaricare gli script alle web view aperte.
private struct FilterToggle: View {
    let platform: Platform
    let filter: PlatformSettingsView.Filter
    @AppStorage private var value: Bool

    init(platform: Platform, filter: PlatformSettingsView.Filter) {
        self.platform = platform
        self.filter = filter
        _value = AppStorage(wrappedValue: filter.defaultValue, filter.key)
    }

    var body: some View {
        Toggle(filter.title, isOn: $value)
            .onChange(of: value) { _, _ in
                Haptics.selection()
                LumeSettings.notifyChanged(platform)
            }
    }
}
