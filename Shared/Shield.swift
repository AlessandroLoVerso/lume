import Foundation
import FamilyControls
import ManagedSettings
import DeviceActivity

extension DeviceActivityName {
    static let postMode = Self("lume.postMode")
}

/// Lo "scudo" Screen Time sulle app originali (Instagram, YouTube…).
/// Usato sia dall'app sia dall'estensione LumeMonitor, che lo rimette a fine Modalità post.
enum Shield {
    private static let store = ManagedSettingsStore()
    private static var defaults: UserDefaults { AppGroup.defaults }

    private static let selectionKey = "lume.selection"
    private static let enabledKey = "lume.shieldEnabled"
    private static let postUntilKey = "lume.postModeUntil"

    /// Le app scelte con il selettore di sistema (token opachi: Lume non sa quali sono).
    static var selection: FamilyActivitySelection {
        get {
            guard let data = defaults.data(forKey: selectionKey),
                  let value = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
            else { return FamilyActivitySelection() }
            return value
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                defaults.set(data, forKey: selectionKey)
            }
        }
    }

    /// true se è stata scelta almeno un'app o una categoria da bloccare.
    static var hasSelection: Bool {
        let s = selection
        return !s.applicationTokens.isEmpty || !s.categoryTokens.isEmpty
    }

    static var isEnabled: Bool {
        get { defaults.bool(forKey: enabledKey) }
        set { defaults.set(newValue, forKey: enabledKey) }
    }

    static var postModeUntil: Date? {
        get { defaults.object(forKey: postUntilKey) as? Date }
        set { defaults.set(newValue, forKey: postUntilKey) }
    }

    // MARK: - Applicare / togliere

    private static func apply() {
        let s = selection
        store.shield.applications = s.applicationTokens.isEmpty ? nil : s.applicationTokens
        store.shield.applicationCategories = s.categoryTokens.isEmpty ? nil : .specific(s.categoryTokens)
    }

    private static func lift() {
        store.shield.applications = nil
        store.shield.applicationCategories = nil
    }

    /// Mette lo stato reale d'accordo con le impostazioni. Si può chiamare quando si vuole.
    static func reconcile() {
        guard isEnabled else { lift(); return }
        if let until = postModeUntil, until > Date() {
            lift()
        } else {
            postModeUntil = nil
            apply()
        }
    }

    // MARK: - Modalità post

    /// Sblocca le app per `minutes` minuti (massimo 15).
    ///
    /// DeviceActivity accetta solo intervalli di almeno 15 minuti, quindi si monitora
    /// un intervallo di 16 minuti e si usa l'avviso "sta per finire" per riattivare
    /// lo scudo esattamente dopo `minutes` minuti (lo fa LumeMonitor).
    static func startPostMode(minutes: Int = 10) throws {
        let minutes = min(max(minutes, 1), 15)
        let start = Date()
        let end = start.addingTimeInterval(16 * 60)
        let calendar = Calendar.current
        let parts: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]

        let schedule = DeviceActivitySchedule(
            intervalStart: calendar.dateComponents(parts, from: start),
            intervalEnd: calendar.dateComponents(parts, from: end),
            repeats: false,
            warningTime: DateComponents(minute: 16 - minutes)
        )

        let center = DeviceActivityCenter()
        center.stopMonitoring([.postMode])
        try center.startMonitoring(.postMode, during: schedule)

        postModeUntil = start.addingTimeInterval(Double(minutes) * 60)
        lift()
    }

    static func endPostMode() {
        DeviceActivityCenter().stopMonitoring([.postMode])
        postModeUntil = nil
        reconcile()
    }
}
