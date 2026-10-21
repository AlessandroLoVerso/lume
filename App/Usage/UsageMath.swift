import Foundation

/// Uso di un giorno: secondi passati su ogni social e contenuti bloccati.
/// Solo Foundation: il file entra anche nei test (Tests/swift-tests.sh).
struct DayUsage: Codable, Equatable {
    /// Giorno nel formato yyyy-MM-dd (calendario locale).
    var day: String
    var seconds: [String: Double] = [:]
    var blocked: [String: Int] = [:]
    var hidden: [String: Int] = [:]

    var totalSeconds: Double { seconds.values.reduce(0, +) }
    /// Pagine bloccate + elementi nascosti.
    var totalFiltered: Int { blocked.values.reduce(0, +) + hidden.values.reduce(0, +) }
    var isEmpty: Bool { totalSeconds == 0 && totalFiltered == 0 }

    func seconds(for platform: Platform) -> Double { seconds[platform.rawValue] ?? 0 }
    func filtered(for platform: Platform) -> Int {
        (blocked[platform.rawValue] ?? 0) + (hidden[platform.rawValue] ?? 0)
    }

    static func key(for date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}

/// Lo storico dell'uso, giorno per giorno. Valore puro: niente orologio, niente disco.
struct UsageLog: Codable, Equatable {
    /// Quanti giorni si conservano (oggi incluso).
    static let retentionDays = 30
    /// Una sessione più lunga di così è quasi certamente un errore (telefono dimenticato acceso).
    static let maxSessionSeconds: Double = 4 * 60 * 60

    var days: [String: DayUsage] = [:]

    init(days: [String: DayUsage] = [:]) { self.days = days }

    func day(_ date: Date, calendar: Calendar = .current) -> DayUsage {
        let key = DayUsage.key(for: date, calendar: calendar)
        return days[key] ?? DayUsage(day: key)
    }

    private mutating func mutate(_ date: Date, calendar: Calendar, _ change: (inout DayUsage) -> Void) {
        let key = DayUsage.key(for: date, calendar: calendar)
        var usage = days[key] ?? DayUsage(day: key)
        change(&usage)
        days[key] = usage
    }

    /// Aggiunge `seconds` di uso terminati a `end`, dividendoli tra i giorni attraversati
    /// (una sessione 23:50–00:10 dà 10 minuti a ieri e 10 a oggi).
    mutating func addSeconds(_ seconds: Double, for platform: Platform, endingAt end: Date,
                             calendar: Calendar = .current) {
        guard seconds > 0, seconds.isFinite else { return }
        var remaining = seconds
        var cursor = end
        while remaining > 0 {
            let dayStart = calendar.startOfDay(for: cursor)
            // Se `cursor` è esattamente mezzanotte, il tempo appartiene al giorno prima.
            let effectiveStart = dayStart == cursor
                ? calendar.date(byAdding: .day, value: -1, to: dayStart) ?? dayStart.addingTimeInterval(-86_400)
                : dayStart
            let available = cursor.timeIntervalSince(effectiveStart)
            let chunk = min(remaining, available)
            let at = cursor.addingTimeInterval(-chunk / 2)
            mutate(at, calendar: calendar) { $0.seconds[platform.rawValue, default: 0] += chunk }
            remaining -= chunk
            cursor = effectiveStart
        }
    }

    mutating func addBlocked(_ count: Int, for platform: Platform, at date: Date, calendar: Calendar = .current) {
        guard count > 0 else { return }
        mutate(date, calendar: calendar) { $0.blocked[platform.rawValue, default: 0] += count }
    }

    mutating func addHidden(_ count: Int, for platform: Platform, at date: Date, calendar: Calendar = .current) {
        guard count > 0 else { return }
        mutate(date, calendar: calendar) { $0.hidden[platform.rawValue, default: 0] += count }
    }

    /// Esattamente `n` giorni, dal più vecchio a quello di `end`; i giorni senza dati sono vuoti.
    func days(last n: Int, endingAt end: Date, calendar: Calendar = .current) -> [DayUsage] {
        guard n > 0 else { return [] }
        let today = calendar.startOfDay(for: end)
        return (0..<n).reversed().map { offset in
            let date = calendar.date(byAdding: .day, value: -offset, to: today) ?? today
            return day(date, calendar: calendar)
        }
    }

    /// Tiene solo gli ultimi `retentionDays` giorni fino a `now`.
    mutating func trim(now: Date, calendar: Calendar = .current) {
        let keep = Set(days(last: Self.retentionDays, endingAt: now, calendar: calendar).map(\.day))
        days = days.filter { keep.contains($0.key) }
    }

    /// Media giornaliera dei secondi sui `n` giorni prima di `end` (oggi escluso: è ancora in corso).
    /// Contano solo i giorni con qualche dato, così chi ha appena installato Lume non vede medie basse.
    /// nil se non c'è nessun giorno con dati.
    func averageSeconds(over n: Int = 7, before end: Date, calendar: Calendar = .current) -> Double? {
        let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: end)) ?? end
        let used = days(last: n, endingAt: yesterday, calendar: calendar).filter { $0.totalSeconds > 0 }
        guard !used.isEmpty else { return nil }
        return Self.totalSeconds(used) / Double(used.count)
    }

    static func totalSeconds(_ days: [DayUsage]) -> Double { days.reduce(0) { $0 + $1.totalSeconds } }
    static func totalFiltered(_ days: [DayUsage]) -> Int { days.reduce(0) { $0 + $1.totalFiltered } }
}

/// Confronto gentile tra oggi e la media.
enum UsageComparison: Equatable {
    case noHistory
    case inLine
    case less(minutes: Int)
    case more(minutes: Int)

    /// Entro 5 minuti (o il 10%) si considera "in linea".
    init(today: Double, average: Double?) {
        guard let average else { self = .noHistory; return }
        let diff = today - average
        let tolerance = max(5 * 60, average * 0.1)
        if abs(diff) < tolerance { self = .inLine; return }
        let minutes = Int((abs(diff) / 60).rounded())
        self = diff < 0 ? .less(minutes: minutes) : .more(minutes: minutes)
    }
}
