import SwiftUI

/// Schermata calma che copre un social durante una routine.
/// Luna che respira, qualche stella, un'ora grande e una via d'uscita lenta:
/// "Ancora 5 minuti" va tenuto premuto, così è una scelta e non un riflesso.
struct RestView: View {
    let routine: Routine

    @State private var appeared = false

    private var title: String { routine.isNight ? "Buonanotte" : "Pausa dai social" }

    private var kindLine: String {
        if routine.isNight { return "Messaggi e notifiche ti aspettano domattina." }
        return "Quello che ti sei perso sarà ancora lì dopo. Goditi questo momento."
    }

    private var subtitle: String {
        let end = routine.currentWindowEnd(after: .now)
            .map { $0.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)) }
            ?? Routine.timeText(routine.endMinutes)
        return "\(routine.name) fino alle \(end)"
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.nightSoft, Theme.background],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            StarField()
                .ignoresSafeArea()
                .opacity(appeared ? 1 : 0)

            VStack(spacing: 0) {
                Spacer(minLength: Theme.Spacing.xxl)

                RestMoon(symbol: routine.isNight ? "moon.stars.fill" : routine.symbol)
                    .padding(.bottom, Theme.Spacing.xxl)

                TimelineView(.everyMinute) { context in
                    Text(context.date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)))
                        .font(.system(size: 56, weight: .light, design: .rounded).monospacedDigit())
                        .foregroundStyle(Theme.night)
                        .contentTransition(.numericText())
                }
                .accessibilityHidden(true)

                Text(title)
                    .font(.lumeLargeTitle)
                    .foregroundStyle(Theme.textPrimary)
                    .padding(.top, Theme.Spacing.s)

                Text(subtitle)
                    .font(.lumeHeadline)
                    .foregroundStyle(Theme.night)
                    .padding(.top, Theme.Spacing.s)

                Text(kindLine)
                    .font(.lumeBody)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, Theme.Spacing.l)
                    .padding(.horizontal, Theme.Spacing.xxl)

                Spacer(minLength: Theme.Spacing.xxl)

                SnoozeHoldButton {
                    RoutineStore.shared.snooze(minutes: 5)
                }
                .padding(.horizontal, Theme.Spacing.xl)
                .padding(.bottom, Theme.Spacing.l)
            }
            .multilineTextAlignment(.center)
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 12)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.9)) { appeared = true }
        }
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Luna

/// La luna (o il simbolo della routine) dentro un alone che respira piano.
private struct RestMoon: View {
    let symbol: String
    @State private var breathe = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Circle()
                .fill(Theme.night.opacity(0.18))
                .frame(width: 190, height: 190)
                .blur(radius: 36)
                .scaleEffect(breathe ? 1.1 : 0.9)
            Circle()
                .fill(Theme.nightSoft)
                .frame(width: 124, height: 124)
                .overlay(Circle().strokeBorder(Theme.night.opacity(0.18), lineWidth: 1))
                .shadow(color: Theme.night.opacity(0.2), radius: 24, y: 8)
            Image(systemName: symbol)
                .font(.system(size: 52, weight: .medium))
                .foregroundStyle(Theme.night)
                .symbolRenderingMode(.hierarchical)
                .offset(y: breathe ? -3 : 3)
        }
        .accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) { breathe = true }
        }
    }
}

// MARK: - Stelle

/// Una manciata di stelle che brillano piano. Posizioni fisse, così non "saltano".
private struct StarField: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Star {
        let x, y, size, phase, speed: Double
    }

    private static let stars: [Star] = {
        var seed: UInt64 = 0x4C554D45
        func next() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double(seed >> 33) / Double(1 << 31)
        }
        return (0..<26).map { _ in
            Star(x: next(), y: next() * 0.55, size: 1.5 + next() * 2.5,
                 phase: next() * .pi * 2, speed: 0.4 + next() * 0.8)
        }
    }()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: reduceMotion)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            Canvas { gc, size in
                for star in Self.stars {
                    let twinkle = reduceMotion ? 0.7 : 0.45 + 0.55 * (0.5 + 0.5 * sin(t * star.speed + star.phase))
                    let rect = CGRect(x: star.x * size.width, y: star.y * size.height,
                                      width: star.size, height: star.size)
                    gc.opacity = twinkle
                    gc.fill(Path(ellipseIn: rect), with: .color(Theme.night.opacity(0.55)))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - "Ancora 5 minuti"

/// Pulsante che si conferma solo tenendolo premuto 1,2 secondi:
/// un anello si riempie, il telefono vibra piano mentre cresce, poi una conferma.
struct SnoozeHoldButton: View {
    var duration: Double = 1.2
    var title = "Ancora 5 minuti"
    let action: () -> Void

    @State private var progress: CGFloat = 0
    @State private var pressing = false
    @State private var done = false
    @State private var ticker: Task<Void, Never>?

    var body: some View {
        VStack(spacing: Theme.Spacing.s) {
            HStack(spacing: Theme.Spacing.m) {
                ZStack {
                    Circle()
                        .stroke(Theme.night.opacity(0.2), lineWidth: 3)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(Theme.night, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Image(systemName: done ? "checkmark" : "hand.tap.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Theme.night)
                        .contentTransition(.symbolEffect(.replace))
                }
                .frame(width: 26, height: 26)

                Text(title)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .background {
                Capsule()
                    .fill(Theme.surface.opacity(0.85))
                    .overlay(alignment: .leading) {
                        GeometryReader { geo in
                            Capsule()
                                .fill(Theme.nightSoft)
                                .frame(width: max(56, geo.size.width * progress))
                                .opacity(progress > 0 ? 1 : 0)
                        }
                    }
                    .clipShape(Capsule())
            }
            .overlay(Capsule().strokeBorder(Theme.night.opacity(pressing ? 0.45 : 0.2), lineWidth: 1))
            .shadow(color: Theme.night.opacity(0.12), radius: 14, y: 6)
            .scaleEffect(pressing ? 0.97 : 1)
            .animation(Theme.quick, value: pressing)
            .contentShape(Capsule())
            .onLongPressGesture(minimumDuration: duration, maximumDistance: 40) {
                complete()
            } onPressingChanged: { isPressing in
                isPressing ? begin() : cancel()
            }

            Text(pressing ? "Continua a tenere premuto…" : "Tieni premuto per continuare")
                .font(.lumeCaption)
                .foregroundStyle(Theme.textTertiary)
                .contentTransition(.opacity)
                .animation(Theme.quick, value: pressing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityHint("Sospende la routine per cinque minuti.")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { complete() }
    }

    private func begin() {
        guard !done else { return }
        pressing = true
        Haptics.tap()
        withAnimation(.linear(duration: duration)) { progress = 1 }
        ticker?.cancel()
        ticker = Task { @MainActor in
            // Colpetti sempre più vicini mentre l'anello si riempie.
            let steps = 4
            for step in 1..<steps {
                try? await Task.sleep(for: .seconds(duration / Double(steps)))
                guard !Task.isCancelled, pressing else { return }
                if step == steps - 1 { Haptics.tap() } else { Haptics.selection() }
            }
        }
    }

    private func cancel() {
        ticker?.cancel()
        guard pressing, !done else { return }
        pressing = false
        withAnimation(.easeOut(duration: 0.3)) { progress = 0 }
    }

    private func complete() {
        guard !done else { return }
        ticker?.cancel()
        done = true
        pressing = false
        progress = 1
        Haptics.success()
        action()
        // Se la vista resta a schermo (es. anteprima), torna pronta dopo un attimo.
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.5))
            done = false
            withAnimation(.easeOut(duration: 0.3)) { progress = 0 }
        }
    }
}

#Preview("Notte") {
    RestView(routine: .defaultNight)
}

#Preview("Concentrazione") {
    RestView(routine: Routine.templates()[1])
}
