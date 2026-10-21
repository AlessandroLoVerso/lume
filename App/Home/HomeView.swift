import SwiftUI

/// Home di Lume: saluto, la "luce di oggi" (tempo, contenuti tolti, routine) e i social in tessere.
/// Tocco su una tessera: apre il social. Pressione lunga: account, cosa nasconde Lume, impostazioni.
struct HomeView: View {
    @ObservedObject private var usage = UsageStore.shared
    @ObservedObject private var prefs = AppPrefs.shared
    @ObservedObject private var routines = RoutineStore.shared
    @ObservedObject private var accounts = AccountStore.shared
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var path: [Platform] = []
    @State private var managingAccounts: Platform?
    @State private var showingHidden: Platform?

    private var platforms: [Platform] { prefs.enabledPlatforms }

    var body: some View {
        NavigationStack(path: $path) {
            TimelineView(.everyMinute) { context in
                let now = context.date
                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                        HomeGreeting(now: now, name: prefs.userName)

                        DailyLightCard(now: now,
                                       today: usage.today,
                                       average: usage.weeklyAverageSeconds(),
                                       routines: routines,
                                       reduceMotion: reduceMotion)

                        if platforms.isEmpty {
                            HomeEmptyPlatforms(reduceMotion: reduceMotion)
                        } else {
                            socialSection
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, Theme.Spacing.s)
                    .padding(.bottom, Theme.Spacing.xxl)
                    .animation(reduceMotion ? nil : Theme.spring, value: platforms)
                }
                .scrollIndicators(.hidden)
                .onChange(of: DayUsage.key(for: now)) { _, _ in usage.refresh() }
            }
            .lumeScreenBackground()
            // Destinazione legata al valore: resta sul suo social anche se, da lì, lo si disattiva.
            .navigationDestination(for: Platform.self) { PlatformSettingsView(platform: $0) }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $managingAccounts) { platform in
                AccountsView(platform: platform)
                    .presentationDetents([.medium, .large])
                    .presentationBackground(Theme.background)
            }
            .sheet(item: $showingHidden) { platform in
                HiddenContentSheet(platform: platform)
                    .presentationDetents([.medium])
                    .presentationBackground(Theme.background)
            }
        }
        .onAppear { usage.refresh() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { usage.refresh() }
        }
    }

    private var socialSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            SectionLabel("I tuoi social")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: Theme.Spacing.m),
                                GridItem(.flexible(), spacing: Theme.Spacing.m)],
                      spacing: Theme.Spacing.m) {
                ForEach(platforms) { platform in
                    HomePlatformTile(platform: platform,
                                 seconds: usage.today.seconds(for: platform),
                                 accounts: accounts,
                                 onManageAccounts: { managingAccounts = platform },
                                 onShowHidden: { showingHidden = platform },
                                 onOpenSettings: { path.append(platform) })
                        .transition(.opacity.combined(with: .scale(scale: 0.94)))
                }
                if platforms.count < Platform.allCases.count {
                    HomeAddPlatformTile(available: Platform.allCases.filter { !platforms.contains($0) },
                                    reduceMotion: reduceMotion)
                }
            }
            Text("Tieni premuto un social per account, filtri e impostazioni.")
                .font(.lumeCaption)
                .foregroundStyle(Theme.textTertiary)
                .padding(.top, Theme.Spacing.xs)
        }
    }
}

// MARK: - Saluto

private struct HomeGreeting: View {
    let now: Date
    let name: String

    private var dateText: String {
        let line = HomeText.dateLine(now)
        return line.prefix(1).uppercased() + line.dropFirst()
    }

    var body: some View {
        HStack(alignment: .center, spacing: Theme.Spacing.m) {
            VStack(alignment: .leading, spacing: 2) {
                Text(dateText)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textSecondary)
                Text(HomeText.greeting(at: now, name: name))
                    .font(.lumeTitle)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer(minLength: Theme.Spacing.s)
            Button {
                Haptics.tap()
                SocialPresenter.shared.showLinkSheet()
            } label: {
                Image(systemName: "link")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 46, height: 46)
                    .background(Theme.accentSoft, in: Circle())
                    .overlay(Circle().strokeBorder(Theme.accent.opacity(0.18), lineWidth: 1))
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("Incolla un link")
            .accessibilityHint("Apri in Lume un link di un social, già filtrato")
        }
        .padding(.top, Theme.Spacing.m)
    }
}
