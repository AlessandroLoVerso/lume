import Foundation

/// Preferenze che servono anche alle estensioni (widget), salvate nell'App Group.
enum SharedPrefs {
    private static let enabledKey = "lume.shared.enabledPlatforms"

    /// Social attivi (rawValue di `Platform`), nell'ordine dell'app.
    static var enabledPlatforms: [String] {
        get { AppGroup.defaults.stringArray(forKey: enabledKey) ?? ["instagram", "youtube", "x"] }
        set { AppGroup.defaults.set(newValue, forKey: enabledKey) }
    }
}
