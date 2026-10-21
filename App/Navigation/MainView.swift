import SwiftUI

enum MainTab: Hashable {
    case home, wellbeing, shield, me
}

/// Barra in basso: Home · Benessere · Blocco · Tu.
/// I social non stanno nella barra: si aprono a schermo intero (Home, widget, schermata di blocco, link).
struct MainView: View {
    @ObservedObject private var presenter = SocialPresenter.shared
    @State private var selection: MainTab = .home

    var body: some View {
        TabView(selection: $selection) {
            HomeView()
                .tabItem { Label("Home", systemImage: "sun.max") }
                .tag(MainTab.home)

            WellbeingView()
                .tabItem { Label("Benessere", systemImage: "leaf") }
                .tag(MainTab.wellbeing)

            ShieldView()
                .tabItem { Label("Blocco", systemImage: "lock.shield") }
                .tag(MainTab.shield)

            SettingsView()
                .tabItem { Label("Tu", systemImage: "person.crop.circle") }
                .tag(MainTab.me)
        }
        .tint(Theme.accent)
        .sensoryFeedback(.selection, trigger: selection)
        .fullScreenCover(item: $presenter.current) { open in
            ImmersiveSocialView(open: open)
                .toastHost()
        }
        .sheet(isPresented: $presenter.isLinkSheetShown) {
            OpenLinkSheet()
                .presentationDetents([.medium])
        }
        .toastHost()
        .onAppear { presenter.mainViewDidAppear() }
        .onDisappear { presenter.mainViewDidDisappear() }
    }
}
