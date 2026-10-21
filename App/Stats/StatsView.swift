import SwiftUI
import Charts

/// Statistiche dentro "Benessere": tempo di oggi, ultimi 7 giorni, contenuti tolti, tempo per social.
/// Solo contenuto (niente NavigationStack): la scheda Benessere la mette nel suo scorrimento.
/// Tutto resta sul telefono.
struct StatsView: View {
    var now: Date = .now

    @ObservedObject private var usage = UsageStore.shared
    @ObservedObject private var prefs = AppPrefs.shared
    @ObservedObject private var routines = RoutineStore.shared

    var body: some View {
        let week = usage.days(last: 7)
        let today = week.last ?? usage.today
        let average = usage.weeklyAverageSeconds()
        VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
            StatsStatusChips(now: now, routines: routines)
            TodayCard(today: today, average: average)
            WeekCard(week: week, average: average)
            PlatformBreakdown(week: week, enabled: prefs.enabledPlatforms)
        }
    }
}

// MARK: - Oggi

private struct TodayCard: View {
    let today: DayUsage
    let average: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            SectionLabel("Oggi")

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text(DurationText.short(today.totalSeconds))
                    .font(.lumeNumber(56))
                    .foregroundStyle(Theme.textPrimary)
                    .contentTransition(.numericText())
                    .animation(Theme.spring, value: today.totalSeconds)
                    .accessibilityLabel("Oggi \(HomeText.spokenDuration(today.totalSeconds)) sui social")
                if today.totalSeconds < 60 {
                    Text("La giornata è tutta tua.")
                        .font(.lumeBody)
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    comparison
                }
            }

            Divider().overlay(Theme.border)

            filteredLine
        }
        .lumeCard(padding: 20)
    }

    @ViewBuilder private var comparison: some View {
        switch UsageComparison(today: today.totalSeconds, average: average) {
        case .noHistory:
            label("Il confronto con la media arriva nei prossimi giorni",
                  symbol: "calendar", color: Theme.textTertiary)
        case .inLine:
            label("In linea con la media", symbol: "equal.circle.fill", color: Theme.textSecondary)
        case .less(let minutes):
            label("\(DurationText.short(Double(minutes * 60))) meno della media",
                  symbol: "arrow.down.circle.fill", color: Theme.success)
        case .more(let minutes):
            label("\(DurationText.short(Double(minutes * 60))) più della media",
                  symbol: "arrow.up.circle.fill", color: Theme.accent)
        }
    }

    private func label(_ text: String, symbol: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: symbol).foregroundStyle(color)
            Text(text).foregroundStyle(Theme.textSecondary)
        }
        .font(.system(size: 15, weight: .medium, design: .rounded))
        .contentTransition(.numericText())
    }

    private var filteredLine: some View {
        let count = today.totalFiltered
        return HStack(spacing: Theme.Spacing.m) {
            Image(systemName: "leaf.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.success)
                .frame(width: 34, height: 34)
                .background(Theme.success.opacity(0.14), in: Circle())
            VStack(alignment: .leading, spacing: 1) {
                Text("\(count)")
                    .font(.lumeNumber(22))
                    .foregroundStyle(Theme.textPrimary)
                    .contentTransition(.numericText())
                    .animation(Theme.spring, value: count)
                Text(count == 1 ? "contenuto tolto di mezzo oggi" : "contenuti tolti di mezzo oggi")
                    .font(.lumeCaption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Settimana

private struct WeekCard: View {
    let week: [DayUsage]
    let average: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            HStack(alignment: .firstTextBaseline) {
                SectionLabel("Ultimi 7 giorni")
                Spacer()
                if let average, average >= 60 {
                    HStack(spacing: 5) {
                        RoundedRectangle(cornerRadius: 1)
                            .stroke(Theme.textTertiary, style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                            .frame(width: 14, height: 1)
                        Text("media \(DurationText.short(average))")
                    }
                    .font(.system(size: 12, weight: .medium, design: .rounded).monospacedDigit())
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize()
                }
            }

            WeekChart(week: week, average: average)
                .frame(height: 140)

            HStack(spacing: Theme.Spacing.m) {
                total(DurationText.short(UsageLog.totalSeconds(week)), caption: "in 7 giorni", symbol: "hourglass")
                total("\(UsageLog.totalFiltered(week))", caption: "tolti in 7 giorni", symbol: "leaf")
            }
        }
        .lumeCard(padding: 20)
    }

    private func total(_ value: String, caption: String, symbol: String) -> some View {
        HStack(spacing: Theme.Spacing.s) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.accent)
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.system(size: 17, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(Theme.textPrimary)
                    .contentTransition(.numericText())
                Text(caption)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

private struct WeekChart: View {
    let week: [DayUsage]
    let average: Double?

    private struct Bar: Identifiable {
        let id: String
        let minutes: Double
        let isToday: Bool
    }

    private var bars: [Bar] {
        week.enumerated().map { index, day in
            Bar(id: day.day, minutes: day.totalSeconds / 60, isToday: index == week.count - 1)
        }
    }

    private var top: Double {
        max(bars.map(\.minutes).max() ?? 0, (average ?? 0) / 60, 10) * 1.1
    }

    var body: some View {
        let top = top
        Chart {
            ForEach(bars) { bar in
                // Un trattino minimo anche nei giorni vuoti, così la settimana si legge sempre.
                BarMark(x: .value("Giorno", bar.id),
                        y: .value("Minuti", max(bar.minutes, top * 0.025)),
                        width: .ratio(0.56))
                    .cornerRadius(6, style: .continuous)
                    .foregroundStyle(bar.isToday ? Theme.accent : Theme.textTertiary.opacity(0.35))
            }
            if let average, average >= 60 {
                RuleMark(y: .value("Media", average / 60))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 4]))
                    .foregroundStyle(Theme.textTertiary.opacity(0.8))
            }
        }
        .chartYScale(domain: 0...top)
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks { value in
                AxisValueLabel {
                    if let key = value.as(String.self) {
                        let isToday = key == week.last?.day
                        Text(HomeText.weekdayInitial(dayKey: key))
                            .font(.system(size: 12, weight: isToday ? .bold : .medium, design: .rounded))
                            .foregroundStyle(isToday ? Theme.accent : Theme.textTertiary)
                    }
                }
            }
        }
        .animation(Theme.spring, value: bars.map(\.minutes))
        .accessibilityElement()
        .accessibilityLabel("Ultimi 7 giorni")
        .accessibilityValue(bars.map { "\(HomeText.weekdayName(dayKey: $0.id)) \(Int($0.minutes.rounded())) minuti" }
            .joined(separator: ", "))
    }
}

// MARK: - Per social

private struct PlatformBreakdown: View {
    let week: [DayUsage]
    let enabled: [Platform]

    enum Period: String, CaseIterable, Identifiable {
        case today = "Oggi"
        case week = "7 giorni"
        var id: String { rawValue }
    }

    @State private var period: Period = .today

    private var days: [DayUsage] { period == .today ? Array(week.suffix(1)) : week }

    private func seconds(_ platform: Platform) -> Double { days.reduce(0) { $0 + $1.seconds(for: platform) } }
    private func filtered(_ platform: Platform) -> Int { days.reduce(0) { $0 + $1.filtered(for: platform) } }

    private var rows: [Platform] {
        Platform.allCases
            .filter { enabled.contains($0) || seconds($0) > 0 || filtered($0) > 0 }
            .sorted { seconds($0) > seconds($1) }
    }

    var body: some View {
        let rows = rows
        let top = max(rows.map { seconds($0) }.max() ?? 0, 1)
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            HStack {
                SectionLabel("Per social")
                Picker("Periodo", selection: $period) {
                    ForEach(Period.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .frame(width: 170)
            }
            .sensoryFeedback(.selection, trigger: period)
            if rows.isEmpty {
                Text("Nessun social attivo")
                    .font(.lumeBody)
                    .foregroundStyle(Theme.textSecondary)
                    .lumeCard()
            } else {
                VStack(spacing: Theme.Spacing.l) {
                    ForEach(rows) { platform in
                        row(platform, fraction: seconds(platform) / top)
                    }
                }
                .lumeCard()
            }
        }
    }

    private func row(_ platform: Platform, fraction: Double) -> some View {
        let seconds = self.seconds(platform)
        let filtered = self.filtered(platform)
        let when = period == .today ? "oggi" : "in 7 giorni"
        return HStack(spacing: Theme.Spacing.m) {
            PlatformGlyph(platform: platform, size: 36)
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(platform.title)
                        .font(.lumeHeadline)
                        .foregroundStyle(Theme.textPrimary)
                    if filtered > 0 {
                        Text("· \(filtered) tolti")
                            .font(.system(size: 12, weight: .medium, design: .rounded).monospacedDigit())
                            .foregroundStyle(Theme.success)
                    }
                    Spacer(minLength: 0)
                    Text(DurationText.short(seconds))
                        .font(.system(size: 15, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(seconds >= 60 ? Theme.textPrimary : Theme.textTertiary)
                        .contentTransition(.numericText())
                }
                Capsule()
                    .fill(Theme.surfaceRaised)
                    .frame(height: 6)
                    .overlay(alignment: .leading) {
                        GeometryReader { proxy in
                            Capsule()
                                .fill(platform.brandColor)
                                .frame(width: seconds > 0 ? max(6, proxy.size.width * fraction) : 0)
                        }
                    }
                    .animation(Theme.spring, value: fraction)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(platform.title)
        .accessibilityValue("\(HomeText.spokenDuration(seconds)) \(when)"
                            + (filtered > 0 ? ", \(filtered) contenuti tolti" : ""))
    }
}

// MARK: - Stato (routine e scudo)

private struct StatsStatusChips: View {
    let now: Date
    @ObservedObject var routines: RoutineStore

    private struct Chip: Identifiable {
        let id: String
        let text: String
        let symbol: String
        let color: Color
        let background: Color
    }

    private var chips: [Chip] {
        var result: [Chip] = []
        if let active = routines.activeRoutine(at: now) {
            let end = active.currentWindowEnd(after: now).map { " fino alle \(HomeText.time($0))" } ?? " in corso"
            result.append(Chip(id: "routine", text: active.name + end, symbol: active.symbol,
                               color: Theme.night, background: Theme.nightSoft))
        } else if let next = routines.nextStart(after: now) {
            let (routine, start) = next
            let when = Calendar.current.isDate(start, inSameDayAs: now) || start.timeIntervalSince(now) < 12 * 3600
                ? "alle \(HomeText.time(start))"
                : "\(HomeText.weekdayName(start)) alle \(HomeText.time(start))"
            result.append(Chip(id: "routine", text: "\(routine.name) \(when)", symbol: routine.symbol,
                               color: Theme.night, background: Theme.nightSoft))
        }
        if let until = Shield.postModeUntil, until > now {
            result.append(Chip(id: "shield", text: "Modalità post fino alle \(HomeText.time(until))",
                               symbol: "square.and.pencil", color: Theme.accent, background: Theme.accentSoft))
        } else if Shield.isEnabled && Shield.hasSelection {
            result.append(Chip(id: "shield", text: "App originali bloccate",
                               symbol: "lock.fill", color: Theme.success,
                               background: Theme.success.opacity(0.14)))
        }
        return result
    }

    var body: some View {
        let chips = chips
        if !chips.isEmpty {
            ScrollView(.horizontal) {
                HStack(spacing: Theme.Spacing.s) {
                    ForEach(chips) { chip in
                        HStack(spacing: 6) {
                            Image(systemName: chip.symbol)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(chip.color)
                            Text(chip.text)
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundStyle(Theme.textPrimary)
                                .contentTransition(.numericText())
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(chip.background, in: Capsule())
                        .transition(.scale(scale: 0.9).combined(with: .opacity))
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.vertical, 2)
                .animation(Theme.spring, value: chips.map(\.text))
            }
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
        }
    }
}
