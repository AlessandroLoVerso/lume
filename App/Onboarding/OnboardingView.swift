import SwiftUI
import FamilyControls
import UserNotifications

/// Le pagine del primo avvio, nell'ordine. `pairing` compare solo se sono state scelte delle app.
enum OnboardingStep: Int, CaseIterable {
    case welcome, platforms, night, shield, pairing, notifications, startPoint, widget, ready
}

/// A che punto è il blocco delle app originali durante l'onboarding.
enum ShieldSetup: Equatable {
    case idle
    case requesting
    case authorized
    /// Permesso negato o non disponibile (sempre così sul simulatore).
    case unavailable
}

/// A che punto è il permesso alle notifiche.
enum NotificationSetup: Equatable {
    case idle, requesting, granted, denied
}

/// Primo avvio: benvenuto, scelta dei social, notte, Screen Time, abbinamento delle app,
/// notifiche, la porta di Lume (widget), Lume nella schermata Home, riepilogo.
struct OnboardingView: View {
    var onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var step: OnboardingStep = .welcome
    @State private var forward = true

    @State private var name = ""
    @State private var selected: [Platform] = [.instagram, .youtube, .x]
    @State private var nightOn = true
    @State private var shieldSetup: ShieldSetup = .idle
    @State private var appSelection = Shield.selection
    @State private var pickerShown = false
    @State private var notifications: NotificationSetup = .idle
    @State private var widgetAdded = false

    private var hasApps: Bool {
        !appSelection.applicationTokens.isEmpty || !appSelection.categoryTokens.isEmpty
    }

    private var shieldActive: Bool { shieldSetup == .authorized && hasApps }

    /// Solo le singole app si possono abbinare a un social (le categorie no).
    private var hasPairableApps: Bool { !appSelection.applicationTokens.isEmpty }

    /// Le pagine visibili, nell'ordine.
    private var steps: [OnboardingStep] {
        OnboardingStep.allCases.filter { $0 != .pairing || hasPairableApps }
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ZStack {
                page
                    .id(step)
                    .transition(pageTransition)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .lumeScreenBackground()
        .familyActivityPicker(isPresented: $pickerShown, selection: $appSelection)
        .onChange(of: appSelection) { _, newValue in
            Shield.selection = newValue
            Shield.isEnabled = !newValue.applicationTokens.isEmpty || !newValue.categoryTokens.isEmpty
            Shield.reconcile()
            if hasApps { Haptics.success() }
        }
        .task { await loadInitialState() }
    }

    // MARK: - Barra in alto

    private var topBar: some View {
        ZStack {
            OnboardingProgressDots(current: step, steps: steps)
            HStack {
                if step != .welcome {
                    Button {
                        Haptics.tap()
                        back()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                            .frame(width: 40, height: 40)
                            .background(Theme.surfaceRaised, in: Circle())
                            .contentShape(Circle())
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel("Indietro")
                    .transition(.opacity.combined(with: .scale(scale: 0.8)))
                }
                Spacer()
            }
        }
        .frame(height: 44)
        .padding(.horizontal, 20)
        .padding(.top, Theme.Spacing.s)
        .animation(Theme.spring, value: step)
    }

    // MARK: - Pagine

    @ViewBuilder
    private var page: some View {
        switch step {
        case .welcome:
            WelcomePage(name: $name) {
                AppPrefs.shared.userName = name.trimmingCharacters(in: .whitespacesAndNewlines)
                Haptics.tap()
                go(to: .platforms)
            }
        case .platforms:
            PlatformsPage(selected: $selected) {
                for platform in Platform.allCases where !selected.contains(platform) {
                    WebModelStore.shared.discard(platform)
                }
                AppPrefs.shared.configure(enabled: selected)
                Haptics.tap()
                go(to: .night)
            }
        case .night:
            NightPage(nightOn: $nightOn) {
                RoutineStore.shared.setEnabled(Routine.nightID, nightOn)
                Haptics.tap()
                go(to: .shield)
            }
        case .shield:
            ShieldPage(platforms: selected,
                       setup: shieldSetup,
                       hasApps: hasApps,
                       appCount: appSelection.applicationTokens.count + appSelection.categoryTokens.count,
                       onActivate: activateShield,
                       onChooseApps: { Haptics.tap(); pickerShown = true },
                       onNext: { Haptics.tap(); go(to: hasPairableApps ? .pairing : .notifications) })
        case .pairing:
            PairingPage { Haptics.tap(); go(to: .notifications) }
        case .notifications:
            NotificationsPage(platform: selected.first,
                              status: notifications,
                              onAllow: requestNotifications,
                              onNext: { Haptics.tap(); go(to: .startPoint) })
        case .startPoint:
            StartPointPage(platforms: selected) { Haptics.tap(); go(to: .widget) }
        case .widget:
            WidgetPage(platforms: selected) { added in
                widgetAdded = added
                go(to: .ready)
            }
        case .ready:
            ReadyPage(name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                      selected: selected,
                      nightOn: nightOn,
                      shieldActive: shieldActive,
                      notificationsOn: notifications == .granted,
                      widgetAdded: widgetAdded,
                      onFinish: finish)
        }
    }

    private var pageTransition: AnyTransition {
        if reduceMotion { return .opacity }
        return .asymmetric(
            insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
            removal: .move(edge: forward ? .leading : .trailing).combined(with: .opacity)
        )
    }

    // MARK: - Navigazione

    private func go(to next: OnboardingStep) {
        forward = next.rawValue >= step.rawValue
        // La direzione deve arrivare alla pagina che esce prima del cambio di pagina.
        Task { @MainActor in
            withAnimation(reduceMotion ? .easeInOut(duration: 0.25) : Theme.spring) { step = next }
        }
    }

    private func back() {
        guard let index = steps.firstIndex(of: step), index > 0 else { return }
        go(to: steps[index - 1])
    }

    // MARK: - Azioni

    private func loadInitialState() async {
        let prefs = AppPrefs.shared
        name = prefs.userName
        // L'ordine dei social è quello della griglia della Home e del widget.
        selected = prefs.enabledPlatforms
        // Rivedendo l'introduzione si parte dalle scelte attuali, non dai valori iniziali.
        if prefs.hasEverOnboarded {
            nightOn = RoutineStore.shared.routines.first { $0.id == Routine.nightID }?.isEnabled ?? false
        }
        if AuthorizationCenter.shared.authorizationStatus == .approved {
            shieldSetup = .authorized
        }
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral: notifications = .granted
        case .denied: notifications = .denied
        default: break
        }
        widgetAdded = await LauncherWidgetCheck.isInstalled()
    }

    private func activateShield() {
        Haptics.tap()
        withAnimation(Theme.quick) { shieldSetup = .requesting }
        Task { @MainActor in
            do {
                try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
                withAnimation(Theme.spring) { shieldSetup = .authorized }
                pickerShown = true
            } catch {
                Haptics.warning()
                withAnimation(Theme.spring) { shieldSetup = .unavailable }
            }
        }
    }

    private func requestNotifications() {
        Haptics.tap()
        withAnimation(Theme.quick) { notifications = .requesting }
        Task { @MainActor in
            let granted = (try? await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound])) ?? false
            withAnimation(Theme.spring) { notifications = granted ? .granted : .denied }
            if granted {
                Haptics.success()
                try? await Task.sleep(for: .milliseconds(700))
                if step == .notifications { go(to: .startPoint) }
            }
        }
    }

    private func finish() {
        AppPrefs.shared.hasOnboarded = true
        Haptics.success()
        onFinish()
    }
}

// MARK: - Puntini di avanzamento

struct OnboardingProgressDots: View {
    let current: OnboardingStep
    var steps: [OnboardingStep] = OnboardingStep.allCases

    private var position: Int { steps.firstIndex(of: current) ?? 0 }

    var body: some View {
        HStack(spacing: 6) {
            ForEach(steps, id: \.self) { step in
                Capsule()
                    .fill(color(for: step))
                    .frame(width: step == current ? 22 : 7, height: 7)
            }
        }
        .animation(Theme.spring, value: current)
        .accessibilityElement()
        .accessibilityLabel("Passo \(position + 1) di \(steps.count)")
    }

    private func color(for step: OnboardingStep) -> Color {
        if step == current { return Theme.accent }
        return step.rawValue < current.rawValue ? Theme.accent.opacity(0.4) : Theme.border
    }
}
