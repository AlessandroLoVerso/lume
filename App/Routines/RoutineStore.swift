import Foundation

/// Le routine dell'utente, salvate sul telefono (UserDefaults, niente cloud).
@MainActor
final class RoutineStore: ObservableObject {
    static let shared = RoutineStore()

    private static let routinesKey = "lume.routines"
    private static let snoozeKey = "lume.routineSnoozedUntil"

    @Published var routines: [Routine] = [] {
        didSet { saveRoutines() }
    }
    /// "Ancora 5 minuti": fino a quando la routine in corso è sospesa.
    @Published private(set) var snoozedUntil: Date? {
        didSet { saveSnooze() }
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.routinesKey),
           let saved = try? JSONDecoder().decode([Routine].self, from: data) {
            routines = saved
        } else {
            routines = [.defaultNight]
        }
        if let until = defaults.object(forKey: Self.snoozeKey) as? Date, until > .now {
            snoozedUntil = until
        }
    }

    // MARK: Stato

    /// La routine in corso a `date`, oppure nil (nessuna, o sospesa con "ancora 5 minuti").
    func activeRoutine(at date: Date = .now) -> Routine? {
        if let snoozedUntil, snoozedUntil > date { return nil }
        return routines.first { $0.isActive(at: date) }
    }

    /// La prossima routine accesa che inizierà dopo `date` (per la Home).
    func nextStart(after date: Date = .now) -> (Routine, Date)? {
        routines
            .compactMap { routine in routine.nextStart(after: date).map { (routine, $0) } }
            .min { $0.1 < $1.1 }
    }

    /// Il prossimo istante in cui `activeRoutine` può cambiare: fine fascia, fine pausa
    /// o inizio di un'altra routine. Utile per programmare un aggiornamento dello schermo.
    func nextChange(after date: Date = .now) -> Date? {
        var candidates: [Date] = routines.compactMap { $0.currentWindowEnd(after: date) }
        candidates += routines.compactMap { $0.nextStart(after: date) }
        if let snoozedUntil, snoozedUntil > date { candidates.append(snoozedUntil) }
        return candidates.filter { $0 > date }.min()
    }

    func routine(id: UUID) -> Routine? { routines.first { $0.id == id } }

    // MARK: Azioni

    func snooze(minutes: Int = 5) {
        snoozedUntil = Date.now.addingTimeInterval(TimeInterval(max(1, minutes) * 60))
    }

    func clearSnooze() { snoozedUntil = nil }

    func setEnabled(_ id: UUID, _ enabled: Bool) {
        guard let index = routines.firstIndex(where: { $0.id == id }) else { return }
        routines[index].isEnabled = enabled
    }

    func upsert(_ routine: Routine) {
        if let index = routines.firstIndex(where: { $0.id == routine.id }) {
            routines[index] = routine
        } else {
            routines.append(routine)
        }
    }

    func delete(_ id: UUID) {
        routines.removeAll { $0.id == id }
    }

    // MARK: Salvataggio

    private func saveRoutines() {
        guard let data = try? JSONEncoder().encode(routines) else { return }
        defaults.set(data, forKey: Self.routinesKey)
    }

    private func saveSnooze() {
        if let snoozedUntil {
            defaults.set(snoozedUntil, forKey: Self.snoozeKey)
        } else {
            defaults.removeObject(forKey: Self.snoozeKey)
        }
    }
}
