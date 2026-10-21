import SwiftUI

/// "Luce di oggi": il tempo sui social come un sole che sale sull'orizzonte,
/// i contenuti tolti di mezzo e lo stato di routine e Modalità post.
struct DailyLightCard: View {
    let now: Date
    let today: DayUsage
    let average: Double?
    @ObservedObject var routines: RoutineStore
    let reduceMotion: Bool

    /// Il sole arriva in cima alla media dei giorni scorsi (almeno 30 minuti; un'ora senza storico).
    private var fraction: Double {
        let reference = max(average ?? 3600, 30 * 60)
        return min(today.totalSeconds / reference, 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            HStack(alignment: .center, spacing: Theme.Spacing.l) {
                SunriseGauge(fraction: fraction, reduceMotion: reduceMotion) {
                    VStack(spacing: 0) {
                        Text(DurationText.short(today.totalSeconds))
                            .font(.lumeNumber(24))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .contentTransition(.numericText())
                        Text(averageCaption)
                            .font(.system(size: 11, weight: .medium, design: .rounded).monospacedDigit())
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(1)
                    }
                }
                .frame(width: 136)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Oggi sui social")
                .accessibilityValue(HomeText.spokenDuration(today.totalSeconds)
                                    + (average.map { ", media \(HomeText.spokenDuration($0))" } ?? ""))

                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("Luce di oggi")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.textSecondary)
                    Text("\(today.totalFiltered)")
                        .font(.lumeNumber(30))
                        .foregroundStyle(Theme.textPrimary)
                        .contentTransition(.numericText())
                    Text(today.totalFiltered == 1 ? "contenuto tolto di mezzo" : "contenuti tolti di mezzo")
                        .font(.lumeCaption)
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                Spacer(minLength: 0)
            }
            .animation(reduceMotion ? nil : Theme.spring, value: today)

            DayStatusLine(now: now, routines: routines)
        }
        .lumeCard(padding: 18)
    }

    private var averageCaption: String {
        guard let average, average >= 60 else { return "oggi" }
        return "media \(DurationText.short(average))"
    }
}

// MARK: - Il sole sull'orizzonte

/// Mezzo arco ambra (l'orizzonte): si riempie da sinistra con un piccolo sole sulla punta.
private struct SunriseGauge<Label: View>: View {
    let fraction: Double
    let reduceMotion: Bool
    @ViewBuilder var label: Label

    @State private var shown: Double = 0
    private let lineWidth: CGFloat = 11

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let radius = (width - lineWidth) / 2
            let center = CGPoint(x: width / 2, y: width / 2)
            let angle = Double.pi * (1 + shown)
            let sun = CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))

            ZStack {
                // Orizzonte.
                Capsule()
                    .fill(Theme.border)
                    .frame(width: width, height: 2)
                    .position(x: center.x, y: center.y + lineWidth / 2 + 3)
                Circle()
                    .trim(from: 0, to: 0.5)
                    .stroke(Theme.surfaceRaised, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(180))
                    .frame(width: radius * 2, height: radius * 2)
                    .position(center)
                Circle()
                    .trim(from: 0, to: 0.5 * max(shown, 0.001))
                    .stroke(LinearGradient(colors: [Color(hex: 0xFFD27A), Theme.accent],
                                           startPoint: .leading, endPoint: .trailing),
                            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(180))
                    .frame(width: radius * 2, height: radius * 2)
                    .position(center)
                // Il sole.
                Circle()
                    .fill(Theme.accent.opacity(0.28))
                    .frame(width: lineWidth * 2.4, height: lineWidth * 2.4)
                    .blur(radius: 4)
                    .position(sun)
                Circle()
                    .fill(Color(hex: 0xFFF4DD))
                    .frame(width: lineWidth * 0.62, height: lineWidth * 0.62)
                    .position(sun)

                label
                    .frame(width: radius * 1.4)
                    .position(x: center.x, y: center.y - 18)
            }
        }
        .aspectRatio(2 / 1.16, contentMode: .fit)
        .onAppear {
            if reduceMotion {
                shown = fraction
            } else {
                withAnimation(.spring(response: 1.1, dampingFraction: 0.9).delay(0.1)) { shown = fraction }
            }
        }
        .onChange(of: fraction) { _, value in
            withAnimation(reduceMotion ? nil : Theme.spring) { shown = value }
        }
    }
}

// MARK: - Stato del momento

/// Una riga: routine in corso, Modalità post, oppure la prossima routine.
private struct DayStatusLine: View {
    let now: Date
    @ObservedObject var routines: RoutineStore

    var body: some View {
        HStack(spacing: Theme.Spacing.s) {
            content
        }
        .font(.system(size: 14, weight: .semibold, design: .rounded).monospacedDigit())
        .foregroundStyle(Theme.textPrimary)
        .lineLimit(1)
        .minimumScaleFactor(0.85)
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(background, in: RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var content: some View {
        if let routine = routines.activeRoutine(at: now) {
            Image(systemName: routine.symbol).foregroundStyle(Theme.night)
            Text(routine.currentWindowEnd(after: now).map { "\(routine.name) fino alle \(HomeText.time($0))" }
                 ?? "\(routine.name) in corso")
        } else if let until = Shield.postModeUntil, until > now {
            Image(systemName: "square.and.pencil").foregroundStyle(Theme.accent)
            Text("Modalità post · ") + Text(timerInterval: min(Date.now, until)...until, countsDown: true)
        } else if let next = routines.nextStart(after: now) {
            Image(systemName: next.0.symbol).foregroundStyle(Theme.night.opacity(0.8))
            Text("\(next.0.name) \(whenText(next.1))")
                .foregroundStyle(Theme.textSecondary)
        } else {
            Image(systemName: "leaf").foregroundStyle(Theme.success)
            Text("Nessuna routine programmata")
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private func whenText(_ start: Date) -> String {
        let soon = Calendar.current.isDate(start, inSameDayAs: now) || start.timeIntervalSince(now) < 12 * 3600
        return soon ? "alle \(HomeText.time(start))" : "\(HomeText.weekdayName(start)) alle \(HomeText.time(start))"
    }

    private var background: Color {
        if routines.activeRoutine(at: now) != nil { return Theme.nightSoft }
        if let until = Shield.postModeUntil, until > now { return Theme.accentSoft }
        return Theme.surfaceRaised
    }
}
