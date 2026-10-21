import Foundation

/// Calendario fisso: gregoriano, Europa/Roma, così i test non dipendono dal Mac.
private let cal: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Europe/Rome")!
    c.firstWeekday = 2
    return c
}()

/// Ottobre 2026: il 19 è lunedì, il 23 venerdì, il 24 sabato, il 25 domenica.
private func day(_ d: Int, _ h: Int, _ m: Int = 0, month: Int = 10) -> Date {
    cal.date(from: DateComponents(year: 2026, month: month, day: d, hour: h, minute: m))!
}

private func routine(_ start: Int, _ end: Int, days: Set<Int> = Routine.everyDay,
                     enabled: Bool = true) -> Routine {
    Routine(id: UUID(), name: "Prova", symbol: "moon.stars.fill",
            startMinutes: start, endMinutes: end, weekdays: days, isEnabled: enabled)
}

func routineTests() {
    let night = routine(23 * 60, 7 * 60)

    test("routine: la notte attraversa la mezzanotte") {
        try expect(night.isActive(at: day(20, 23, 30), calendar: cal))
        try expect(night.isActive(at: day(21, 2), calendar: cal))
        try expect(night.isActive(at: day(21, 6, 59), calendar: cal))
        try expect(!night.isActive(at: day(21, 7), calendar: cal), "alle 7 è finita")
        try expect(!night.isActive(at: day(21, 12), calendar: cal))
        try expect(!night.isActive(at: day(21, 22, 59), calendar: cal))
        try expect(night.isActive(at: day(21, 23), calendar: cal), "alle 23 inizia")
    }

    test("routine: fascia diurna senza mezzanotte") {
        let focus = routine(9 * 60, 13 * 60, days: Routine.workdays)
        try expect(focus.isActive(at: day(19, 10), calendar: cal))
        try expect(!focus.isActive(at: day(19, 13), calendar: cal))
        try expect(!focus.isActive(at: day(24, 10), calendar: cal), "sabato no")
    }

    test("routine: conta il giorno in cui la fascia inizia") {
        let fridayOnly = routine(23 * 60, 7 * 60, days: [6])
        try expect(fridayOnly.isActive(at: day(23, 23, 30), calendar: cal), "venerdì sera")
        try expect(fridayOnly.isActive(at: day(24, 2), calendar: cal), "sabato alle 2, iniziata venerdì")
        try expect(!fridayOnly.isActive(at: day(24, 23, 30), calendar: cal), "sabato sera no")
        try expect(!fridayOnly.isActive(at: day(23, 2), calendar: cal), "venerdì alle 2: iniziata giovedì")
    }

    test("routine: inizio uguale alla fine vale tutto il giorno") {
        let allDay = routine(0, 0, days: [1])
        try expect(allDay.isActive(at: day(25, 0), calendar: cal))
        try expect(allDay.isActive(at: day(25, 23, 59), calendar: cal))
        try expect(!allDay.isActive(at: day(26, 0), calendar: cal))
        try expect(!allDay.isActive(at: day(24, 12), calendar: cal))
        try expectEqual(allDay.durationMinutes, 1440)
        try expectEqual(allDay.timeRangeText, "Tutto il giorno")
    }

    test("routine: spenta o senza giorni non è mai attiva") {
        let off = routine(23 * 60, 7 * 60, enabled: false)
        try expect(!off.isActive(at: day(21, 2), calendar: cal))
        try expectEqual(off.currentWindowEnd(after: day(21, 2), calendar: cal), nil)
        try expectEqual(off.nextStart(after: day(21, 2), calendar: cal), nil)
        let noDays = routine(23 * 60, 7 * 60, days: [])
        try expect(!noDays.isActive(at: day(21, 2), calendar: cal))
    }

    test("routine: currentWindowEnd") {
        try expectEqual(night.currentWindowEnd(after: day(20, 23, 30), calendar: cal), day(21, 7))
        try expectEqual(night.currentWindowEnd(after: day(21, 3), calendar: cal), day(21, 7))
        try expectEqual(night.currentWindowEnd(after: day(21, 12), calendar: cal), nil)
        // Due giorni interi di fila si sommano.
        let weekend = routine(0, 0, days: Routine.weekend)
        try expectEqual(weekend.currentWindowEnd(after: day(24, 10), calendar: cal), day(26, 0))
    }

    test("routine: nextStart") {
        try expectEqual(night.nextStart(after: day(21, 12), calendar: cal), day(21, 23))
        try expectEqual(night.nextStart(after: day(21, 23), calendar: cal), day(22, 23)) // escluso l istante stesso
        try expectEqual(night.nextStart(after: day(21, 2), calendar: cal), day(21, 23))
        let focus = routine(9 * 60, 13 * 60, days: Routine.workdays)
        try expectEqual(focus.nextStart(after: day(23, 14), calendar: cal), day(26, 9)) // dopo venerdì, lunedì
    }

    test("routine: ora legale (25 ottobre 2026, notte di 9 ore)") {
        try expect(night.isActive(at: day(25, 6, 30), calendar: cal))
        try expectEqual(night.currentWindowEnd(after: day(25, 2), calendar: cal), day(25, 7))
    }

    test("routine: testi") {
        try expectEqual(night.timeRangeText, "23:00 – 07:00")
        try expectEqual(night.durationText, "8 h")
        try expectEqual(routine(20 * 60, 21 * 60 + 30).durationText, "1 h 30")
        try expectEqual(Routine.daysSummary(Routine.everyDay), "Ogni giorno")
        try expectEqual(Routine.daysSummary(Routine.workdays), "Lun–Ven")
        try expectEqual(Routine.daysSummary(Routine.weekend), "Weekend")
        try expectEqual(Routine.daysSummary([2, 4, 6]), "Lun, Mer, Ven")
        try expectEqual(Routine.daysSummary([2, 3, 4, 5]), "Lun–Gio")
        try expectEqual(Routine.daysSummary([6, 7, 1]), "Ven–Dom")
        try expectEqual(Routine.daysSummary([]), "Nessun giorno")
    }

    test("routine: Notte predefinita spenta e modelli") {
        try expectEqual(Routine.defaultNight.id, Routine.nightID)
        try expect(!Routine.defaultNight.isEnabled)
        try expectEqual(Routine.templates().map(\.name), ["Notte", "Concentrazione", "Cena"])
    }
}
