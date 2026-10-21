import SwiftUI
import FamilyControls
import UserNotifications

/// Scheda "Blocco": app originali bloccate con Screen Time, abbinamento ai social, Modalità post.
struct ShieldView: View {
    @State private var selection = Shield.selection
    @State private var pickerShown = false
    @State private var shieldOn = Shield.isEnabled
    @State private var postUntil = Shield.postModeUntil
    @State private var errorText: String?
    @State private var pairedCount = 0
    /// Permesso delle notifiche: senza, il pulsante "Vai su Lume" dello scudo non arriva a Lume. nil finché non è letto.
    @State private var notificationStatus: UNAuthorizationStatus?
    @Environment(\.scenePhase) private var scenePhase

    private static let postMinutes = 10

    private var chosenCount: Int { selection.applicationTokens.count + selection.categoryTokens.count }
    private var hasSelection: Bool { chosenCount > 0 }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                    hero
                    if showsNotificationWarning {
                        notificationWarning
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                    screenTimeSection
                    appsSection
                    pairingSection
                    postModeSection
                    howItWorks
                }
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.top, Theme.Spacing.s)
                .padding(.bottom, Theme.Spacing.xxl)
            }
            .lumeScreenBackground()
            .navigationTitle("Blocco")
            .familyActivityPicker(isPresented: $pickerShown, selection: $selection)
            .onChange(of: selection) { _, newValue in
                Shield.selection = newValue
                Shield.reconcile()
                refreshPairing()
            }
            .onChange(of: shieldOn) { _, on in
                // Il ripristino dopo un permesso negato non deve ripartire (e cancellare l'errore).
                guard on != Shield.isEnabled else { return }
                Task { await setShield(on) }
            }
            .task(id: postUntil) {
                // A fine Modalità post la scheda torna al pulsante di avvio.
                guard let until = postUntil, until > .now else { return }
                try? await Task.sleep(for: .seconds(until.timeIntervalSinceNow + 0.5))
                guard !Task.isCancelled else { return }
                Shield.reconcile()
                PostModeLiveActivity.reconcile(postModeUntil: Shield.postModeUntil)
                withAnimation(Theme.spring) { postUntil = Shield.postModeUntil }
            }
            .onAppear {
                Shield.reconcile()
                selection = Shield.selection
                shieldOn = Shield.isEnabled
                postUntil = Shield.postModeUntil
                refreshPairing()
            }
            .task { await refreshNotificationStatus() }
            .onChange(of: scenePhase) { _, phase in
                // Torna dalle Impostazioni: rilegge il permesso.
                guard phase == .active else { return }
                Task { await refreshNotificationStatus() }
            }
        }
    }

    // MARK: - Stato

    private enum Status {
        case off, empty, unlocked(Date), on
    }

    private var status: Status {
        if !shieldOn { return .off }
        if !hasSelection { return .empty }
        if let until = postUntil, until > .now { return .unlocked(until) }
        return .on
    }

    private var hero: some View {
        let (symbol, title, detail, color): (String, String, String, Color) = {
            switch status {
            case .off:
                return ("shield.slash", "Blocco spento",
                        "Le app originali si aprono come sempre, con Reels e Shorts.", Theme.textSecondary)
            case .empty:
                return ("shield", "Nessuna app scelta",
                        "Scegli le app da bloccare: aprendole, ti rimandano a Lume.", Theme.accent)
            case .unlocked(let until):
                return ("lock.open.fill", "Sbloccate fino alle \(until.formatted(date: .omitted, time: .shortened))",
                        "Modalità post attiva: poi si riblocca da sola.", Theme.accent)
            case .on:
                return ("checkmark.shield.fill", "App originali bloccate",
                        blockedDetail, Theme.success)
            }
        }()

        return HStack(alignment: .center, spacing: Theme.Spacing.l) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 64, height: 64)
                Image(systemName: symbol)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(color)
                    .contentTransition(.symbolEffect(.replace))
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text(title)
                    .font(.lumeTitle)
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(detail)
                    .font(.lumeCaption)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .lumeCard(padding: 20)
        .accessibilityElement(children: .combine)
        .animation(Theme.spring, value: title)
    }

    private var blockedDetail: String {
        let apps = chosenCount == 1 ? "1 scelta" : "\(chosenCount) scelte"
        let paired = selection.applicationTokens.isEmpty
            ? ""
            : " · \(pairedCount) di \(selection.applicationTokens.count) collegate"
        return "\(apps)\(paired). Aprendole, ti rimandano a Lume."
    }

    // MARK: - Notifiche

    private var showsNotificationWarning: Bool {
        guard shieldOn, let notificationStatus else { return false }
        switch notificationStatus {
        case .authorized, .provisional, .ephemeral: return false
        default: return true
        }
    }

    private var notificationWarning: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            HStack(alignment: .top, spacing: Theme.Spacing.m) {
                Image(systemName: "bell.slash")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 40, height: 40)
                    .background(Theme.accentSoft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Notifiche spente")
                        .font(.lumeHeadline)
                        .foregroundStyle(Theme.textPrimary)
                    Text("Senza notifiche, «Vai su Lume» sulla schermata di blocco non può portarti qui.")
                        .font(.lumeCaption)
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Button {
                Haptics.tap()
                Task { await enableNotifications() }
            } label: {
                Label("Attiva le notifiche", systemImage: "bell")
            }
            .buttonStyle(SecondaryButtonStyle())
        }
        .lumeCard()
    }

    private func refreshNotificationStatus() async {
        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        withAnimation(Theme.spring) { notificationStatus = status }
    }

    /// Chiede il permesso se non è mai stato chiesto, altrimenti apre le impostazioni delle notifiche di Lume.
    private func enableNotifications() async {
        if notificationStatus == .notDetermined {
            await requestNotifications()
        } else if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
            await UIApplication.shared.open(url)
        }
    }

    /// Serve per la notifica "<social> è pronto in Lume" dalla schermata di blocco. L'esito finisce nella scheda
    /// "Notifiche spente" (anche un errore: si rilegge lo stato reale).
    private func requestNotifications() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        await refreshNotificationStatus()
    }

    // MARK: - Screen Time

    private var screenTimeSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            SectionLabel("Screen Time")
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                Toggle(isOn: $shieldOn) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Blocca le app originali")
                            .font(.lumeHeadline)
                            .foregroundStyle(Theme.textPrimary)
                        Text("Instagram, YouTube e gli altri mostrano una schermata che ti porta in Lume.")
                            .font(.lumeCaption)
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .tint(Theme.accent)

                if let errorText {
                    Label(errorText, systemImage: "exclamationmark.triangle.fill")
                        .font(.lumeCaption)
                        .foregroundStyle(Theme.danger)
                        .fixedSize(horizontal: false, vertical: true)
                        .transition(.opacity)
                }
            }
            .lumeCard()
        }
    }

    private var appsSection: some View {
        Button {
            Haptics.tap()
            pickerShown = true
        } label: {
            HStack(spacing: Theme.Spacing.m) {
                Image(systemName: "square.grid.2x2.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 40, height: 40)
                    .background(Theme.accentSoft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Scegli le app da bloccare")
                        .font(.lumeHeadline)
                        .foregroundStyle(Theme.textPrimary)
                    Text(chosenCount == 0 ? "Nessuna scelta" : (chosenCount == 1 ? "1 scelta" : "\(chosenCount) scelte"))
                        .font(.lumeCaption)
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.textTertiary)
            }
            .lumeCard(padding: 16)
        }
        .buttonStyle(PressableStyle())
    }

    // MARK: - Abbinamento

    private var pairingSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            SectionLabel("Collega le tue app")
            AppPairingView(tokens: selection.applicationTokens) {
                refreshPairing()
            }
        }
    }

    private func refreshPairing() {
        pairedCount = AppPairing.pairedCount(in: selection.applicationTokens)
    }

    // MARK: - Modalità post

    private var postModeSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            SectionLabel("Modalità post")
            Group {
                if let until = postUntil, until > .now {
                    activePostMode(until: until)
                } else {
                    idlePostMode
                }
            }
            .lumeCard()
            Text("Riapre le app originali per \(Self.postMinutes) minuti, per pubblicare un post o una storia. Poi si riblocca da sola.")
                .font(.lumeCaption)
                .foregroundStyle(Theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Theme.Spacing.xs)
        }
    }

    private var idlePostMode: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            HStack(spacing: Theme.Spacing.m) {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 40, height: 40)
                    .background(Theme.accentSoft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Devi pubblicare qualcosa?")
                        .font(.lumeHeadline)
                        .foregroundStyle(Theme.textPrimary)
                    Text(shieldOn && hasSelection
                         ? "Sblocca le app originali per \(Self.postMinutes) minuti."
                         : "Disponibile quando il blocco è acceso.")
                        .font(.lumeCaption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            Button {
                startPostMode()
            } label: {
                Label("Sblocca per \(Self.postMinutes) minuti", systemImage: "lock.open")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(!(shieldOn && hasSelection))
            .opacity(shieldOn && hasSelection ? 1 : 0.45)
        }
    }

    private func activePostMode(until: Date) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            HStack(alignment: .firstTextBaseline) {
                Label("Sbloccate", systemImage: "lock.open.fill")
                    .font(.lumeHeadline)
                    .foregroundStyle(Theme.accent)
                Spacer()
                Text(timerInterval: Date.now...until, countsDown: true)
                    .font(.lumeNumber(34))
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.trailing)
            }
            ProgressView(timerInterval: until.addingTimeInterval(-Double(Self.postMinutes) * 60)...until,
                         countsDown: true) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .tint(Theme.accent)
            Text("Si riblocca alle \(until.formatted(date: .omitted, time: .shortened)).")
                .font(.lumeCaption)
                .foregroundStyle(Theme.textSecondary)
            Button {
                Shield.endPostMode()
                PostModeLiveActivity.end()
                Haptics.tap()
                withAnimation(Theme.spring) { postUntil = nil }
            } label: {
                Label("Riblocca adesso", systemImage: "lock.fill")
            }
            .buttonStyle(SecondaryButtonStyle())
        }
    }

    private func startPostMode() {
        do {
            try Shield.startPostMode(minutes: Self.postMinutes)
            if let until = Shield.postModeUntil { PostModeLiveActivity.start(until: until) }
            Haptics.success()
            withAnimation(Theme.spring) {
                errorText = nil
                postUntil = Shield.postModeUntil
            }
        } catch {
            Haptics.warning()
            withAnimation(Theme.spring) {
                errorText = "Impossibile avviare la Modalità post: \(error.localizedDescription)"
            }
        }
    }

    // MARK: - Come funziona

    private var howItWorks: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            SectionLabel("Come funziona")
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                step("hand.tap", "Apri l'app vera: al suo posto trovi la schermata ambra di Lume.")
                step("bell.badge", "Tocca «Vai su Lume»: arriva una notifica. Screen Time non può aprire altre app, la notifica sì.")
                step("leaf", "Tocca la notifica e sei nel social, dentro Lume, senza Reels e Shorts.")
            }
            .lumeCard()
        }
    }

    private func step(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: Theme.Spacing.m) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 24)
            Text(text)
                .font(.lumeCaption)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Interruttore

    private func setShield(_ on: Bool) async {
        guard on else {
            Shield.isEnabled = false
            Shield.endPostMode()
            PostModeLiveActivity.end()
            withAnimation(Theme.spring) {
                postUntil = nil
                errorText = nil
            }
            return
        }
        withAnimation(Theme.spring) { errorText = nil }
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            await requestNotifications()
            Shield.isEnabled = true
            Shield.reconcile()
            Haptics.success()
            if !hasSelection { pickerShown = true }
        } catch {
            Haptics.warning()
            withAnimation(Theme.spring) {
                errorText = "Permesso di Screen Time non concesso: \(error.localizedDescription)"
            }
            // Shield.isEnabled è ancora false: il guard in onChange non riparte e l'errore resta.
            shieldOn = false
        }
    }
}
