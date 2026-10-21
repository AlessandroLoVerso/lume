import SwiftUI

// Pezzi comuni delle schermate dei social: finestra di login, barra di caricamento,
// avviso "non supportato", conteggio del tempo.

/// Finestra di login aperta dalla pagina, con il suo pulsante per chiuderla.
struct PopupSheet: View {
    let popup: PopupWindow
    let close: () -> Void

    var body: some View {
        NavigationStack {
            WebView(webView: popup.webView)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(popup.webView.url?.host ?? "Accesso")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Chiudi", action: close)
                    }
                }
        }
    }
}

/// Barra sottile ambra mentre la pagina carica.
struct LoadingBar: View {
    let progress: Double
    let isLoading: Bool

    var body: some View {
        GeometryReader { proxy in
            Capsule()
                .fill(Theme.accent)
                .frame(width: proxy.size.width * max(0.06, progress), height: 2.5)
                .animation(.easeOut(duration: 0.25), value: progress)
        }
        .frame(height: 2.5)
        .opacity(isLoading ? 1 : 0)
        .animation(.easeOut(duration: 0.35), value: isLoading)
        .accessibilityHidden(true)
    }
}

/// Snapchat per web rifiuta i browser dei telefoni: lo diciamo con calma, senza pagina rotta.
struct UnsupportedCard: View {
    let platform: Platform
    let retry: () -> Void

    var body: some View {
        VStack(spacing: Theme.Spacing.l) {
            Spacer()
            PlatformGlyph(platform: platform, size: 64)
            Text("\(platform.title) non funziona da qui")
                .font(.lumeTitle)
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)
            Text("\(platform.title) per web è pensato per i computer e per ora rifiuta i browser dei telefoni. Le altre app in Lume funzionano normalmente.")
                .font(.lumeBody)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
            Button("Riprova", action: retry)
                .buttonStyle(SecondaryButtonStyle())
                .padding(.top, Theme.Spacing.s)
            Spacer()
        }
        .padding(Theme.Spacing.xxl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
    }
}

// MARK: - Tempo passato sui social

/// Il tempo conta solo con il social sullo schermo, l'app attiva e nessuna routine in corso.
struct UsageTracker: ViewModifier {
    let platform: Platform
    let paused: Bool

    @Environment(\.scenePhase) private var scenePhase
    @State private var isVisible = false

    private var shouldCount: Bool { isVisible && scenePhase == .active && !paused }

    func body(content: Content) -> some View {
        content
            .onAppear {
                isVisible = true
                update()
            }
            .onDisappear {
                // Qui niente onChange: la vista sta sparendo e non lo riceverebbe più.
                isVisible = false
                UsageStore.shared.endSession(platform)
                // Lo stesso social riaperto subito (widget, notifica): la nuova vista è già comparsa
                // e la sua sessione va riaperta.
                if SocialPresenter.shared.current?.platform == platform, scenePhase == .active, !paused {
                    UsageStore.shared.beginSession(platform)
                }
            }
            .onChange(of: scenePhase) { _, _ in update() }
            .onChange(of: paused) { _, _ in update() }
    }

    private func update() {
        if shouldCount {
            UsageStore.shared.beginSession(platform)
        } else {
            UsageStore.shared.endSession(platform)
        }
    }
}

extension View {
    func trackUsage(of platform: Platform, paused: Bool) -> some View {
        modifier(UsageTracker(platform: platform, paused: paused))
    }
}
