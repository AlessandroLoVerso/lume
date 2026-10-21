import Foundation

func usageTests() {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "Europe/Rome")!
    func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, _ min: Int = 0) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    test("usage: chiave del giorno") {
        try expectEqual(DayUsage.key(for: date(2026, 3, 7, 0, 5), calendar: cal), "2026-03-07")
    }

    test("usage: sessione nello stesso giorno") {
        var log = UsageLog()
        log.addSeconds(600, for: .instagram, endingAt: date(2026, 10, 21, 15), calendar: cal)
        log.addSeconds(300, for: .instagram, endingAt: date(2026, 10, 21, 16), calendar: cal)
        log.addSeconds(120, for: .youtube, endingAt: date(2026, 10, 21, 16), calendar: cal)
        let day = log.day(date(2026, 10, 21), calendar: cal)
        try expectEqual(day.seconds["instagram"], 900)
        try expectEqual(day.totalSeconds, 1020)
    }

    test("usage: sessione divisa a mezzanotte") {
        var log = UsageLog()
        // 23:50 → 00:10
        log.addSeconds(20 * 60, for: .youtube, endingAt: date(2026, 10, 21, 0, 10), calendar: cal)
        try expectEqual(log.days["2026-10-20"]?.seconds["youtube"], 600)
        try expectEqual(log.days["2026-10-21"]?.seconds["youtube"], 600)
    }

    test("usage: sessione che finisce esattamente a mezzanotte") {
        var log = UsageLog()
        log.addSeconds(300, for: .x, endingAt: date(2026, 10, 21, 0, 0), calendar: cal)
        try expectEqual(log.days["2026-10-20"]?.seconds["x"], 300)
        try expect(log.days["2026-10-21"] == nil, "nessun dato sul giorno nuovo")
    }

    test("usage: sessione su più giorni") {
        var log = UsageLog()
        // dalle 22:00 del 19 alle 02:00 del 21 = 28 h
        log.addSeconds(28 * 3600, for: .reddit, endingAt: date(2026, 10, 21, 2), calendar: cal)
        try expectEqual(log.days["2026-10-19"]?.totalSeconds, 2 * 3600)
        try expectEqual(log.days["2026-10-20"]?.totalSeconds, 24 * 3600)
        try expectEqual(log.days["2026-10-21"]?.totalSeconds, 2 * 3600)
    }

    test("usage: giorni vuoti riempiti, dal più vecchio") {
        var log = UsageLog()
        log.addSeconds(60, for: .instagram, endingAt: date(2026, 10, 18), calendar: cal)
        log.addBlocked(2, for: .instagram, at: date(2026, 10, 21), calendar: cal)
        let days = log.days(last: 7, endingAt: date(2026, 10, 21, 9), calendar: cal)
        try expectEqual(days.count, 7)
        try expectEqual(days.map(\.day), ["2026-10-15", "2026-10-16", "2026-10-17", "2026-10-18",
                                          "2026-10-19", "2026-10-20", "2026-10-21"])
        try expectEqual(days[3].totalSeconds, 60)
        try expect(days[0].isEmpty && days[5].isEmpty)
        try expectEqual(days[6].blocked["instagram"], 2)
    }

    test("usage: giorni a cavallo del cambio d'ora") {
        var log = UsageLog()
        log.addSeconds(60, for: .instagram, endingAt: date(2026, 10, 26), calendar: cal)
        let days = log.days(last: 3, endingAt: date(2026, 10, 26, 23, 30), calendar: cal)
        try expectEqual(days.map(\.day), ["2026-10-24", "2026-10-25", "2026-10-26"])
    }

    test("usage: si tengono solo gli ultimi 30 giorni") {
        var log = UsageLog()
        for offset in 0..<40 {
            let d = cal.date(byAdding: .day, value: -offset, to: date(2026, 10, 21))!
            log.addSeconds(60, for: .instagram, endingAt: d, calendar: cal)
        }
        log.trim(now: date(2026, 10, 21, 20), calendar: cal)
        try expectEqual(log.days.count, 30)
        try expect(log.days["2026-09-22"] != nil, "il 30º giorno resta")
        try expect(log.days["2026-09-21"] == nil, "il 31º giorno se ne va")
    }

    test("usage: totali di tempo e contenuti filtrati") {
        var log = UsageLog()
        log.addSeconds(600, for: .instagram, endingAt: date(2026, 10, 20), calendar: cal)
        log.addSeconds(900, for: .youtube, endingAt: date(2026, 10, 21), calendar: cal)
        log.addBlocked(3, for: .instagram, at: date(2026, 10, 20), calendar: cal)
        log.addBlocked(1, for: .youtube, at: date(2026, 10, 21), calendar: cal)
        log.addHidden(5, for: .instagram, at: date(2026, 10, 21), calendar: cal)
        log.addHidden(0, for: .instagram, at: date(2026, 10, 21), calendar: cal)
        let days = log.days(last: 7, endingAt: date(2026, 10, 21), calendar: cal)
        try expectEqual(UsageLog.totalSeconds(days), 1500)
        try expectEqual(UsageLog.totalFiltered(days), 9)
        try expectEqual(days.last?.totalFiltered, 6)
        try expectEqual(days.last?.filtered(for: .instagram), 5)
    }

    test("usage: media dei 7 giorni prima di oggi") {
        var log = UsageLog()
        try expect(log.averageSeconds(before: date(2026, 10, 21), calendar: cal) == nil, "senza storico")
        log.addSeconds(600, for: .instagram, endingAt: date(2026, 10, 19), calendar: cal)
        log.addSeconds(1800, for: .instagram, endingAt: date(2026, 10, 20), calendar: cal)
        log.addSeconds(9999, for: .instagram, endingAt: date(2026, 10, 21), calendar: cal) // oggi: escluso
        log.addSeconds(9999, for: .instagram, endingAt: date(2026, 10, 13), calendar: cal) // 8 giorni fa: escluso
        try expectEqual(log.averageSeconds(over: 7, before: date(2026, 10, 21, 18), calendar: cal), 1200)
    }

    test("usage: confronto con la media") {
        try expectEqual(UsageComparison(today: 600, average: nil), .noHistory)
        try expectEqual(UsageComparison(today: 1800, average: 1900), .inLine)
        try expectEqual(UsageComparison(today: 600, average: 1320), .less(minutes: 12))
        try expectEqual(UsageComparison(today: 3600, average: 1800), .more(minutes: 30))
    }

    test("usage: codifica JSON andata e ritorno") {
        var log = UsageLog()
        log.addSeconds(42, for: .snapchat, endingAt: date(2026, 10, 21), calendar: cal)
        log.addHidden(4, for: .facebook, at: date(2026, 10, 21), calendar: cal)
        let data = try JSONEncoder().encode(log)
        try expectEqual(try JSONDecoder().decode(UsageLog.self, from: data), log)
    }
}
