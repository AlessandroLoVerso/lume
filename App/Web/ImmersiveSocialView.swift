import SwiftUI

/// Un social a schermo intero, "come se fosse l'app vera": niente barre di Lume, solo una pillola
/// in alto con il tempo della sessione. Scorrendo dal bordo in basso si torna alla Home di Lume.
struct ImmersiveSocialView: View {
    let open: OpenSocial

    @ObservedObject private var accounts = AccountStore.shared
    @ObservedObject private var routines = RoutineStore.shared

    // Fuori dalla vista con `.id(account)`: cambiare account non chiude i fogli.
    @State private var addingAccount = false
    @State private var managingAccounts = false
    @State private var sessionStart = Date.now

    var body: some View {
        let model = WebModelStore.shared.model(for: open.platform)
        // Ricontrolla le routine ogni 15 secondi (inizio e fine fascia, "ancora 5 minuti").
        TimelineView(.periodic(from: .now, by: 15)) { context in
            let routine = routines.activeRoutine(at: context.date)
            ImmersiveContent(model: model, openID: open.id, sessionStart: sessionStart,
                             addingAccount: $addingAccount, managingAccounts: $managingAccounts)
                .id(model.account.id)
                .overlay {
                    if let routine {
                        RestView(routine: routine)
                            .overlay(alignment: .topLeading) { leaveButton }
                            .transition(.opacity.combined(with: .scale(scale: 1.02)))
                    }
                }
                .animation(Theme.spring, value: routine?.id)
                // Durante una routine il tempo non conta e i video si fermano.
                .trackUsage(of: open.platform, paused: routine != nil)
                .onChange(of: routine?.id) { _, id in
                    if id != nil { model.pauseMedia() }
                }
        }
        .onAppear {
            sessionStart = .now
            model.startSession()
            if let url = open.url { model.load(url) }
        }
        .onDisappear {
            // Chiuso il social, niente video che continuano sotto la Home.
            // Eccezione voluta: l'audio di YouTube, se l'hai attivato.
            if !(open.platform == .youtube && LumeSettings.youtubeBackgroundAudio) {
                model.pauseMedia()
            }
        }
        .sheet(isPresented: $addingAccount) {
            AddAccountSheet(platform: open.platform)
                .presentationDetents([.height(320)])
        }
        .sheet(isPresented: $managingAccounts) {
            AccountsView(platform: open.platform)
        }
    }

    /// Durante una routine la schermata calma copre tutto: questa è l'uscita verso la Home di Lume.
    private var leaveButton: some View {
        Button {
            Haptics.tap()
            SocialPresenter.shared.close(id: open.id)
        } label: {
            Label("Torna a Lume", systemImage: "chevron.left")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial, in: Capsule())
        }
        .buttonStyle(PressableStyle())
        .padding(.leading, Theme.Spacing.l)
        .padding(.top, Theme.Spacing.s)
    }
}

private struct ImmersiveContent: View {
    @ObservedObject var model: WebModel
    let openID: OpenSocial.ID
    let sessionStart: Date
    @Binding var addingAccount: Bool
    @Binding var managingAccounts: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Quanto è salito il dito dal bordo in basso (negativo = verso l'alto).
    @GestureState private var lift: CGFloat = 0
    @State private var closing = false

    private var pageBackground: Color { model.pageColor ?? Theme.background }

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 0) {
                sessionBar
                ZStack(alignment: .top) {
                    WebView(webView: model.webView)
                    LoadingBar(progress: model.progress, isLoading: model.isLoading)
                    if model.isUnsupported {
                        UnsupportedCard(platform: model.platform, retry: model.reload)
                            .transition(.opacity)
                    }
                }
                // iPhone con tasto Home: nessun bordo sicuro in basso, la striscia per tornare a Lume
                // ha uno spazio suo e non copre la barra del sito.
                if proxy.safeAreaInsets.bottom == 0 {
                    Color.clear.frame(height: Self.swipeStripHeight)
                }
            }
            .background(pageBackground.ignoresSafeArea())
            // Effetto "app che si chiude": mentre sali dal bordo, la pagina si rimpicciolisce.
            .clipShape(RoundedRectangle(cornerRadius: progress(of: lift) * 44 + (closing ? 44 : 0),
                                        style: .continuous))
            .scaleEffect(closing ? 0.6 : 1 - progress(of: lift) * 0.12)
            .opacity(closing ? 0 : 1)
            .overlay(alignment: .bottom) {
                homeSwipeArea(bottomInset: proxy.safeAreaInsets.bottom)
                    .environment(\.colorScheme, model.pageIsDark ? .dark : .light)
            }
        }
        // Barra di stato e bordo in basso prendono il colore della pagina; il nero si vede solo
        // mentre l'app "si chiude" scorrendo verso l'alto.
        .background((lift < 0 || closing ? Color.black : pageBackground).ignoresSafeArea())
        // Il primo scorrimento dal bordo in basso arriva a Lume (torna alla Home); il secondo è di iOS.
        .defersSystemGestures(on: .bottom)
        .persistentSystemOverlays(.hidden)
        .sheet(item: $model.popup) { popup in
            PopupSheet(popup: popup, close: model.closePopup)
        }
    }

    // MARK: - Pillola in alto

    private var sessionBar: some View {
        HStack {
            Menu {
                if model.canGoBack {
                    Button { model.goBack() } label: { Label("Indietro", systemImage: "chevron.left") }
                }
                Button { model.reload() } label: { Label("Ricarica", systemImage: "arrow.clockwise") }
                Button { model.goHome() } label: { Label("Pagina iniziale", systemImage: "house") }
                Section("Account") {
                    ForEach(AccountStore.shared.accounts(for: model.platform)) { account in
                        Button {
                            Haptics.selection()
                            AccountStore.shared.setActive(account, for: model.platform)
                        } label: {
                            if account == model.account {
                                Label(account.name, systemImage: "checkmark")
                            } else {
                                Text(account.name)
                            }
                        }
                    }
                    Button { addingAccount = true } label: {
                        Label("Aggiungi account", systemImage: "person.badge.plus")
                    }
                    if AccountStore.shared.hasMultipleAccounts(model.platform) {
                        Button { managingAccounts = true } label: {
                            Label("Gestisci account", systemImage: "person.2")
                        }
                    }
                }
                Button { close() } label: { Label("Torna a Lume", systemImage: "leaf") }
            } label: {
                LeafPill(start: sessionStart, removed: model.sessionBlocked, onDark: model.pageIsDark)
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .accessibilityLabel("Lume: menu di \(model.platform.title)")
            Spacer()
        }
        .padding(.leading, Theme.Spacing.m)
        .padding(.vertical, 4)
        .background(pageBackground)
    }

    // MARK: - Ritorno alla Home

    private static let swipeStripHeight: CGFloat = 20

    /// Striscia sul bordo in basso: si scorre verso l'alto per tornare a Lume.
    private func homeSwipeArea(bottomInset: CGFloat) -> some View {
        Capsule()
            .fill(Color.primary.opacity(0.35))
            .frame(width: 134, height: 5)
            .frame(maxWidth: .infinity)
            .frame(height: bottomInset > 0 ? bottomInset : Self.swipeStripHeight, alignment: .center)
            .contentShape(Rectangle())
            .offset(y: bottomInset)
            .gesture(
                DragGesture(minimumDistance: 6, coordinateSpace: .global)
                    .updating($lift) { value, state, _ in
                        state = min(0, value.translation.height)
                    }
                    .onEnded { value in
                        if value.translation.height < -50 || value.predictedEndTranslation.height < -160 {
                            close()
                        }
                    }
            )
            .accessibilityElement()
            .accessibilityLabel("Torna alla Home di Lume")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { close() }
    }

    private func progress(of lift: CGFloat) -> CGFloat {
        min(1, max(0, -lift / 300))
    }

    private func close() {
        guard !closing else { return }
        Haptics.tap()
        if reduceMotion {
            SocialPresenter.shared.close(id: openID)
            return
        }
        withAnimation(.easeIn(duration: 0.22)) { closing = true }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(220))
            // La copertura sparisce senza la sua animazione verso il basso: l'effetto è già fatto.
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) { SocialPresenter.shared.close(id: openID) }
        }
    }
}

/// La "foglia" di Lume in alto a sinistra: da quanti minuti sei qui e quante cose Lume ha tolto
/// di mezzo (il pallino). Toccandola si apre il menu.
private struct LeafPill: View {
    let start: Date
    let removed: Int
    /// La pagina sotto è scura: colori chiari.
    let onDark: Bool

    var body: some View {
        TimelineView(.periodic(from: start, by: 30)) { context in
            HStack(spacing: 5) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                        .padding(3)
                    if removed > 0 {
                        Text(removed > 99 ? "99+" : "\(removed)")
                            .font(.system(size: 8, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 3)
                            .frame(minWidth: 12, minHeight: 12)
                            .background(Color(hex: 0xE08A12), in: Capsule())
                            .offset(x: 6, y: -4)
                            .contentTransition(.numericText())
                    }
                }
                Text(Self.minutes(from: start, to: context.date))
                    .font(.system(size: 13, weight: .semibold, design: .rounded).monospacedDigit())
            }
            .foregroundStyle(onDark ? Color.white : Color(hex: 0x1F1A14))
            .padding(.leading, 6)
            .padding(.trailing, 10)
            .padding(.vertical, 4)
            .background(onDark ? Color.white.opacity(0.14) : Color(hex: 0xE08A12).opacity(0.10), in: Capsule())
            .animation(Theme.quick, value: removed)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityValue(removed == 0 ? "Nessun contenuto tolto" : "\(removed) contenuti tolti")
    }

    static func minutes(from start: Date, to now: Date) -> String {
        let minutes = Int(now.timeIntervalSince(start) / 60)
        return minutes < 1 ? "ora" : "\(minutes) min"
    }
}
