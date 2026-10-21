import Foundation

/// Tempo passato su ogni social e contenuti bloccati, giorno per giorno. Tutto resta sul telefono.
@MainActor
final class UsageStore: ObservableObject {
    static let shared = UsageStore()

    private static let storageKey = "lume.usage"
    /// Ogni quanto si salva il tempo mentre un social è aperto (così la Home sale dal vivo).
    private static let flushInterval: TimeInterval = 30

    @Published private(set) var today = DayUsage(day: DayUsage.key(for: .now))
    /// Cambia a ogni modifica dello storico: utile alle viste che mostrano più giorni.
    @Published private(set) var revision = 0

    private var log: UsageLog
    /// Inizio del tratto non ancora contato, per social.
    private var openSessions: [Platform: Date] = [:]
    /// Inizio vero della sessione, per il tetto di 4 ore.
    private var sessionStarts: [Platform: Date] = [:]
    private var flushTimer: Timer?
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.storageKey),
           let saved = try? JSONDecoder().decode(UsageLog.self, from: data) {
            log = saved
        } else {
            log = UsageLog()
        }
        log.trim(now: .now)
        publish()
    }

    // MARK: - Sessioni

    /// Il social è sullo schermo e l'app è attiva: il tempo comincia a contare.
    func beginSession(_ platform: Platform) {
        guard openSessions[platform] == nil else { return }
        let now = Date()
        openSessions[platform] = now
        sessionStarts[platform] = now
        startTimerIfNeeded()
    }

    /// Il social non è più visibile (altra scheda, app in background).
    func endSession(_ platform: Platform) {
        guard openSessions[platform] != nil else { return }
        account(platform, until: .now)
        openSessions[platform] = nil
        sessionStarts[platform] = nil
        if openSessions.isEmpty { stopTimer() }
        save()
    }

    /// Conta il tempo dall'ultimo conteggio fino a `now`, senza superare 4 ore per sessione.
    private func account(_ platform: Platform, until now: Date) {
        guard let from = openSessions[platform], let start = sessionStarts[platform] else { return }
        let cap = start.addingTimeInterval(UsageLog.maxSessionSeconds)
        let end = min(now, cap)
        let elapsed = end.timeIntervalSince(from)
        if elapsed > 0 { log.addSeconds(elapsed, for: platform, endingAt: end) }
        openSessions[platform] = max(from, end)
    }

    private func flush() {
        let now = Date()
        for platform in openSessions.keys { account(platform, until: now) }
        save()
    }

    private func startTimerIfNeeded() {
        guard flushTimer == nil else { return }
        let timer = Timer(timeInterval: Self.flushInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.flushIfOpen() }
        }
        timer.tolerance = 5
        RunLoop.main.add(timer, forMode: .common)
        flushTimer = timer
    }

    private func flushIfOpen() {
        guard !openSessions.isEmpty else { stopTimer(); return }
        flush()
    }

    private func stopTimer() {
        flushTimer?.invalidate()
        flushTimer = nil
    }

    // MARK: - Contenuti filtrati

    /// Una pagina bloccata con redirect (Reel, Short, Esplora…).
    func recordBlocked(_ platform: Platform, count: Int = 1) {
        log.addBlocked(count, for: platform, at: .now)
        save()
    }

    /// Elementi nascosti dagli script (post suggeriti, sponsorizzati…).
    func recordHidden(_ platform: Platform, count: Int) {
        log.addHidden(count, for: platform, at: .now)
        save()
    }

    // MARK: - Lettura

    /// Gli ultimi `n` giorni, dal più vecchio a oggi (giorni senza dati inclusi, vuoti).
    func days(last n: Int) -> [DayUsage] {
        log.days(last: n, endingAt: .now)
    }

    /// Media giornaliera dei 7 giorni prima di oggi (solo giorni usati), nil senza storico.
    func weeklyAverageSeconds() -> Double? {
        log.averageSeconds(over: 7, before: .now)
    }

    /// Ricalcola `today` (per esempio dopo la mezzanotte, senza nuovi dati).
    func refresh() {
        if !openSessions.isEmpty { flush() } else { publish() }
    }

    /// Cancella tutte le statistiche.
    func reset() {
        log = UsageLog()
        let now = Date()
        for platform in openSessions.keys {
            openSessions[platform] = now
            sessionStarts[platform] = now
        }
        defaults.removeObject(forKey: Self.storageKey)
        publish()
    }

    // MARK: - Disco

    private func save() {
        log.trim(now: .now)
        if let data = try? JSONEncoder().encode(log) {
            defaults.set(data, forKey: Self.storageKey)
        }
        publish()
    }

    private func publish() {
        let current = log.day(.now)
        if current != today { today = current }
        revision &+= 1
    }
}
