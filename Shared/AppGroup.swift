import Foundation

/// Spazio condiviso tra l'app e l'estensione Screen Time (stessa App Group).
/// L'identificativo arriva dall'Info.plist (chiave LumeAppGroup = group.<bundle id>).
enum AppGroup {
    static let id: String =
        Bundle.main.object(forInfoDictionaryKey: "LumeAppGroup") as? String ?? "group.lume"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: id) ?? .standard
    }
}
