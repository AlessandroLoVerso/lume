import Foundation

/// Una fascia oraria in cui Lume chiude i social con una schermata calma (es. Notte 23–7).
/// Solo Foundation: il file entra anche nei test (Tests/swift-tests.sh).
struct Routine: Codable, Identifiable, Equatable, Hashable {
    var id: UUID
    var name: String
    /// Simbolo di sistema (SF Symbols), es. "moon.stars.fill".
    var symbol: String
    /// Minuti dalla mezzanotte. Se `end <= start` la fascia attraversa la mezzanotte.
    /// Se `start == end` la fascia dura 24 ore.
    var startMinutes: Int
    var endMinutes: Int
    /// Giorni in cui inizia, numerazione di Calendar: 1 = domenica … 7 = sabato.
    /// Conta il giorno di INIZIO: venerdì 23–7 è attiva anche sabato alle 2.
    var weekdays: Set<Int>
    var isEnabled: Bool

    /// Identificativo fisso della routine "Notte" predefinita.
    static let nightID = UUID(uuidString: "6E1D0000-0000-4000-8000-000000000001")!

    static let minutesPerDay = 24 * 60
    static let everyDay: Set<Int> = [1, 2, 3, 4, 5, 6, 7]
    static let workdays: Set<Int> = [2, 3, 4, 5, 6]
    static let weekend: Set<Int> = [1, 7]

    /// Durata della fascia in minuti (da 1 a 1440).
    var durationMinutes: Int {
        let start = Self.clamp(startMinutes), end = Self.clamp(endMinutes)
        return end > start ? end - start : end - start + Self.minutesPerDay
    }

    var isNight: Bool { id == Self.nightID }

    /// true se `date` cade dentro la fascia (e la routine è attiva).
    func isActive(at date: Date, calendar: Calendar = .current) -> Bool {
        containingWindow(at: date, calendar: calendar) != nil
    }

    /// Se la fascia è in corso a `date`, quando finisce.
    /// Fasce attaccate (es. "tutto il giorno" ogni giorno) si sommano, fino a una settimana.
    func currentWindowEnd(after date: Date, calendar: Calendar = .current) -> Date? {
        guard var window = containingWindow(at: date, calendar: calendar) else { return nil }
        for _ in 0..<7 {
            guard let next = containingWindow(at: window.end, calendar: calendar),
                  next.end > window.end else { break }
            window = next
        }
        return window.end
    }

    /// Il prossimo inizio della fascia dopo `date` (escluso), entro otto giorni.
    func nextStart(after date: Date, calendar: Calendar = .current) -> Date? {
        guard isEnabled, !weekdays.isEmpty else { return nil }
        let today = calendar.startOfDay(for: date)
        for offset in 0...8 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  weekdays.contains(calendar.component(.weekday, from: day)),
                  let start = Self.wallClock(startMinutes, on: day, calendar: calendar)
            else { continue }
            if start > date { return start }
        }
        return nil
    }

    // MARK: Interno

    /// La finestra (inizio, fine) che contiene `date`, cercando tra quella iniziata oggi e ieri.
    private func containingWindow(at date: Date, calendar: Calendar) -> (start: Date, end: Date)? {
        guard isEnabled, !weekdays.isEmpty else { return nil }
        let today = calendar.startOfDay(for: date)
        for offset in [0, -1] {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  weekdays.contains(calendar.component(.weekday, from: day)),
                  let start = Self.wallClock(startMinutes, on: day, calendar: calendar),
                  let endDay = calendar.date(byAdding: .day, value: crossesMidnight ? 1 : 0, to: day),
                  let end = Self.wallClock(endMinutes, on: endDay, calendar: calendar)
            else { continue }
            if start <= date && date < end { return (start, end) }
        }
        return nil
    }

    /// La fascia finisce il giorno dopo (anche "tutto il giorno").
    private var crossesMidnight: Bool { Self.clamp(endMinutes) <= Self.clamp(startMinutes) }

    /// L'ora "da orologio" di quel giorno: con il cambio d'ora la notte dura 7 o 9 ore, non 8 fisse.
    private static func wallClock(_ minutes: Int, on day: Date, calendar: Calendar) -> Date? {
        let m = clamp(minutes)
        return calendar.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: day)
    }

    private static func clamp(_ minutes: Int) -> Int {
        ((minutes % minutesPerDay) + minutesPerDay) % minutesPerDay
    }
}

// MARK: - Modelli e testi

extension Routine {
    /// La routine "Notte" predefinita: spenta finché l'onboarding non la accende.
    static let defaultNight = Routine(id: nightID, name: "Notte", symbol: "moon.stars.fill",
                                      startMinutes: 23 * 60, endMinutes: 7 * 60,
                                      weekdays: everyDay, isEnabled: false)

    /// Modelli proposti da "Nuova routine".
    static func templates() -> [Routine] {
        [
            Routine(id: UUID(), name: "Notte", symbol: "moon.stars.fill",
                    startMinutes: 23 * 60, endMinutes: 7 * 60, weekdays: everyDay, isEnabled: true),
            Routine(id: UUID(), name: "Concentrazione", symbol: "brain.head.profile",
                    startMinutes: 9 * 60, endMinutes: 13 * 60, weekdays: workdays, isEnabled: true),
            Routine(id: UUID(), name: "Cena", symbol: "fork.knife",
                    startMinutes: 20 * 60, endMinutes: 21 * 60 + 30, weekdays: everyDay, isEnabled: true),
        ]
    }

    /// Una routine nuova da riempire.
    static func blank() -> Routine {
        Routine(id: UUID(), name: "", symbol: "leaf.fill",
                startMinutes: 14 * 60, endMinutes: 15 * 60, weekdays: everyDay, isEnabled: true)
    }

    /// "07:05"
    static func timeText(_ minutes: Int) -> String {
        let m = clamp(minutes)
        return String(format: "%02d:%02d", m / 60, m % 60)
    }

    /// "23:00 – 07:00", oppure "Tutto il giorno".
    var timeRangeText: String {
        if Self.clamp(startMinutes) == Self.clamp(endMinutes) { return "Tutto il giorno" }
        return "\(Self.timeText(startMinutes)) – \(Self.timeText(endMinutes))"
    }

    /// "8 h", "1 h 30", "45 min".
    var durationText: String {
        let d = durationMinutes
        if d < 60 { return "\(d) min" }
        return d % 60 == 0 ? "\(d / 60) h" : String(format: "%d h %02d", d / 60, d % 60)
    }

    /// Giorni in ordine italiano, da lunedì a domenica.
    static let mondayFirst = [2, 3, 4, 5, 6, 7, 1]
    static let shortDayNames = [1: "Dom", 2: "Lun", 3: "Mar", 4: "Mer", 5: "Gio", 6: "Ven", 7: "Sab"]
    static let fullDayNames = [1: "domenica", 2: "lunedì", 3: "martedì", 4: "mercoledì",
                               5: "giovedì", 6: "venerdì", 7: "sabato"]
    static let dayInitials = [1: "D", 2: "L", 3: "M", 4: "M", 5: "G", 6: "V", 7: "S"]

    /// "Ogni giorno", "Lun–Ven", "Weekend", "Lun–Gio", "Lun, Mer, Ven", "Nessun giorno".
    var daysSummary: String { Self.daysSummary(weekdays) }

    static func daysSummary(_ days: Set<Int>) -> String {
        let valid = days.intersection(everyDay)
        if valid.isEmpty { return "Nessun giorno" }
        if valid == everyDay { return "Ogni giorno" }
        if valid == workdays { return "Lun–Ven" }
        if valid == weekend { return "Weekend" }
        let ordered = mondayFirst.filter(valid.contains)
        let indices = ordered.compactMap { mondayFirst.firstIndex(of: $0) }
        let contiguous = indices.count >= 3 && indices.last! - indices.first! == indices.count - 1
        let names = ordered.compactMap { shortDayNames[$0] }
        if contiguous { return "\(names.first!)–\(names.last!)" }
        return names.joined(separator: ", ")
    }
}
