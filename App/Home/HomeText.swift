import Foundation

/// Testi e date in italiano per Home, Statistiche e account.
enum HomeText {
    private static let italian = Locale(identifier: "it_IT")
    /// Numerazione di Calendar: 1 = domenica … 7 = sabato.
    private static let dayInitials = [1: "D", 2: "L", 3: "M", 4: "M", 5: "G", 6: "V", 7: "S"]
    private static let dayNames = [1: "domenica", 2: "lunedì", 3: "martedì", 4: "mercoledì",
                                   5: "giovedì", 6: "venerdì", 7: "sabato"]

    static func greeting(at date: Date, name: String, calendar: Calendar = .current) -> String {
        let hour = calendar.component(.hour, from: date)
        let base: String
        switch hour {
        case 5..<12: base = "Buongiorno"
        case 12..<18: base = "Buon pomeriggio"
        case 18..<23: base = "Buonasera"
        default: base = "Buonanotte"
        }
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? base : "\(base), \(name)"
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = italian
        f.setLocalizedDateFormatFromTemplate("EEEEdMMMM")
        return f
    }()

    /// "martedì 21 ottobre".
    static func dateLine(_ date: Date) -> String {
        dateFormatter.string(from: date).replacingOccurrences(of: ",", with: "")
    }

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = italian
        f.dateFormat = "HH:mm"
        return f
    }()

    /// "07:00".
    static func time(_ date: Date) -> String { timeFormatter.string(from: date) }

    private static let dayKeyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private static func date(dayKey: String) -> Date? { dayKeyFormatter.date(from: dayKey) }

    /// "L", "M", "M", "G", "V", "S", "D".
    static func weekdayInitial(dayKey: String) -> String {
        guard let date = date(dayKey: dayKey) else { return "" }
        return dayInitials[Calendar.current.component(.weekday, from: date)] ?? ""
    }

    static func weekdayName(dayKey: String) -> String {
        guard let date = date(dayKey: dayKey) else { return "" }
        return weekdayName(date)
    }

    /// "martedì".
    static func weekdayName(_ date: Date) -> String {
        dayNames[Calendar.current.component(.weekday, from: date)] ?? ""
    }

    /// "1 ora e 5 minuti", per VoiceOver.
    static func spokenDuration(_ seconds: Double) -> String {
        let minutes = Int((seconds / 60).rounded())
        let h = minutes / 60, m = minutes % 60
        let mText = m == 1 ? "1 minuto" : "\(m) minuti"
        guard h > 0 else { return mText }
        let hText = h == 1 ? "1 ora" : "\(h) ore"
        return m == 0 ? hText : "\(hText) e \(mText)"
    }

    /// Iniziali per l'avatar di un account: "Lavoro" → "L", "Mario Rossi" → "MR".
    static func initials(_ name: String) -> String {
        let words = name.split(whereSeparator: { $0.isWhitespace || $0 == "-" || $0 == "_" })
        let letters = words.prefix(2).compactMap(\.first).map { String($0).uppercased() }
        return letters.isEmpty ? "?" : letters.joined()
    }
}
