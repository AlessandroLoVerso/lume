import AVFoundation
import SwiftUI
import UserNotifications

@main
struct LumeApp: App {
    @UIApplicationDelegateAdaptor(LumeAppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // L'audio dei video continua a schermo spento o in un'altra app (YouTube).
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                // lume://open/<social>, lume://link?url=…, lume://paste (widget, schermata di blocco)
                .onOpenURL { SocialPresenter.shared.handle(deepLink: $0) }
        }
        .onChange(of: scenePhase) { _, phase in
            // Ogni volta che torni nell'app ricontrolla lo scudo:
            // se la Modalità post è scaduta, le app originali tornano bloccate.
            guard phase == .active else { return }
            Shield.reconcile()
            PostModeLiveActivity.reconcile(postModeUntil: Shield.postModeUntil)
        }
    }
}

/// Onboarding al primo avvio, poi l'app.
struct RootView: View {
    @ObservedObject private var prefs = AppPrefs.shared

    var body: some View {
        ZStack {
            if prefs.hasOnboarded {
                MainView()
                    .transition(.opacity)
            } else {
                OnboardingView {
                    withAnimation(Theme.spring) { prefs.hasOnboarded = true }
                }
                .transition(.opacity)
            }
        }
        .animation(Theme.spring, value: prefs.hasOnboarded)
        .tint(Theme.accent)
    }
}

/// Tocchi sulle notifiche "Apri <social>" mandate dalla schermata di blocco.
final class LumeAppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        let info = response.notification.request.content.userInfo
        let platformID = info["lume.open"] as? String
        let action = info["lume.action"] as? String
        await MainActor.run {
            if let platformID, let platform = Platform(rawValue: platformID) {
                SocialPresenter.shared.open(platform)
            } else if action == "link" {
                SocialPresenter.shared.showLinkSheet()
            }
        }
    }

    /// Con Lume aperta, la notifica si vede lo stesso.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
