import Foundation
import OSLog
import WebKit

/// Un account su un social. Ognuno ha cookie e dati suoi, separati dagli altri.
struct SocialAccount: Codable, Identifiable, Equatable, Hashable {
    let id: UUID
    var name: String

    /// L'account principale usa l'archivio dati predefinito di WebKit (quello di sempre).
    static let primaryID = UUID(uuidString: "00000000-0000-4000-8000-00000000A001")!
    static let primary = SocialAccount(id: primaryID, name: "Principale")

    var isPrimary: Bool { id == Self.primaryID }
}

/// Più account per social: ogni account extra vive in un `WKWebsiteDataStore` suo (iOS 17).
/// Niente password salvate da Lume: restano i cookie del sito, sul telefono.
@MainActor
final class AccountStore: ObservableObject {
    static let shared = AccountStore()

    /// Account per social, principale compreso.
    static let maxAccounts = 10

    private let defaults = UserDefaults.standard
    private let accountsKey = "lume.accounts"
    private let activeKey = "lume.activeAccounts"

    /// Account extra per social (il principale è sempre presente e non sta qui).
    @Published private var extra: [Platform: [SocialAccount]] = [:]
    @Published private var active: [Platform: UUID] = [:]

    private init() {
        if let data = defaults.data(forKey: accountsKey),
           let saved = try? JSONDecoder().decode([Platform: [SocialAccount]].self, from: data) {
            extra = saved
        }
        if let data = defaults.data(forKey: activeKey),
           let saved = try? JSONDecoder().decode([Platform: UUID].self, from: data) {
            active = saved
        }
    }

    private func save() {
        defaults.set(try? JSONEncoder().encode(extra), forKey: accountsKey)
        defaults.set(try? JSONEncoder().encode(active), forKey: activeKey)
    }

    func accounts(for platform: Platform) -> [SocialAccount] {
        [.primary] + (extra[platform] ?? [])
    }

    func activeAccount(for platform: Platform) -> SocialAccount {
        let id = active[platform] ?? SocialAccount.primaryID
        return accounts(for: platform).first { $0.id == id } ?? .primary
    }

    func hasMultipleAccounts(_ platform: Platform) -> Bool {
        !(extra[platform] ?? []).isEmpty
    }

    func setActive(_ account: SocialAccount, for platform: Platform) {
        guard activeAccount(for: platform) != account else { return }
        active[platform] = account.id
        save()
    }

    /// Crea un account nuovo (vuoto: si accede dal sito) e lo rende attivo.
    @discardableResult
    func add(named name: String, for platform: Platform) -> SocialAccount {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let count = accounts(for: platform).count + 1
        let account = SocialAccount(id: UUID(), name: trimmed.isEmpty ? "Account \(count)" : trimmed)
        extra[platform, default: []].append(account)
        active[platform] = account.id
        save()
        return account
    }

    func rename(_ account: SocialAccount, to name: String, for platform: Platform) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = extra[platform]?.firstIndex(of: account) else { return }
        extra[platform]?[index].name = trimmed
        save()
    }

    /// Elimina un account extra: subito dall'elenco (così nessuna web view lo riapre),
    /// poi i suoi dati (cookie, cache) dal telefono.
    func remove(_ account: SocialAccount, for platform: Platform) {
        guard !account.isPrimary else { return }
        extra[platform]?.removeAll { $0 == account }
        if active[platform] == account.id { active[platform] = SocialAccount.primaryID }
        save()
        WebModelStore.shared.discardAccount(account.id, of: platform)
        Task { await Self.deleteData(of: account.id) }
    }

    /// Dati rimasti di account eliminati (es. app chiusa mentre si cancellavano): via all'avvio.
    func removeOrphanedData() async {
        let known = Set(Platform.allCases.flatMap { extra[$0] ?? [] }.map(\.id))
        for id in await WKWebsiteDataStore.allDataStoreIdentifiers where !known.contains(id) {
            await Self.deleteData(of: id)
        }
    }

    private static let log = Logger(subsystem: "Lume", category: "Account")

    /// WebKit libera l'archivio solo quando nessuna web view lo usa più: qualche tentativo.
    private static func deleteData(of id: UUID) async {
        for _ in 0..<12 {
            do {
                try await WKWebsiteDataStore.remove(forIdentifier: id)
                return
            } catch {
                try? await Task.sleep(for: .milliseconds(500))
            }
        }
        log.error("Dati dell'account \(id) ancora in uso: li riprovo al prossimo avvio")
    }

    func dataStore(for account: SocialAccount) -> WKWebsiteDataStore {
        account.isPrimary ? .default() : WKWebsiteDataStore(forIdentifier: account.id)
    }
}
