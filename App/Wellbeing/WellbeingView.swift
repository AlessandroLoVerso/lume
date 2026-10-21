import SwiftUI

/// Scheda "Benessere": come va oggi, la settimana, il tempo per social e le routine.
/// Un solo scorrimento; le routine si modificano nella loro schermata (RoutinesView).
struct WellbeingView: View {
    @ObservedObject private var usage = UsageStore.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var confirmingReset = false

    var body: some View {
        NavigationStack {
            TimelineView(.everyMinute) { context in
                let now = context.date
                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                        StatsView(now: now)
                        RoutinesSummaryCard(now: now)
                        resetSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, Theme.Spacing.s)
                    .padding(.bottom, Theme.Spacing.xxl)
                }
                .scrollIndicators(.hidden)
                .onChange(of: DayUsage.key(for: now)) { _, _ in usage.refresh() }
            }
            .lumeScreenBackground()
            .navigationTitle("Benessere")
            .confirmationDialog("Azzerare le statistiche?", isPresented: $confirmingReset, titleVisibility: .visible) {
                Button("Azzera le statistiche", role: .destructive) {
                    usage.reset()
                    Haptics.warning()
                }
                Button("Annulla", role: .cancel) {}
            } message: {
                Text("Tempo e contenuti tolti di tutti i giorni verranno cancellati dal telefono. Le routine restano.")
            }
        }
        .onAppear { usage.refresh() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { usage.refresh() }
        }
    }

    private var resetSection: some View {
        VStack(spacing: Theme.Spacing.m) {
            Button(role: .destructive) {
                confirmingReset = true
            } label: {
                Label("Azzera le statistiche", systemImage: "arrow.counterclockwise")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.danger)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(Theme.danger.opacity(0.1), in: Capsule())
            }
            .buttonStyle(PressableStyle())

            Label("Le statistiche restano su questo telefono: niente server, niente tracciamento.",
                  systemImage: "lock.fill")
                .font(.lumeCaption)
                .foregroundStyle(Theme.textTertiary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
        .padding(.top, Theme.Spacing.s)
    }
}

// MARK: - Routine

/// Le routine in breve, con un interruttore ciascuna e il passaggio alla schermata completa.
private struct RoutinesSummaryCard: View {
    let now: Date
    @ObservedObject private var store = RoutineStore.shared

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            SectionLabel("Routine")
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                if store.routines.isEmpty {
                    HStack(spacing: Theme.Spacing.m) {
                        icon("moon.zzz.fill", active: false)
                        Text("Una pausa a orari fissi aiuta a staccare senza pensarci.")
                            .font(.lumeBody)
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    ForEach(store.routines) { routine in
                        row(routine)
                        if routine.id != store.routines.last?.id {
                            Divider().overlay(Theme.border)
                        }
                    }
                }

                NavigationLink {
                    RoutinesView()
                } label: {
                    HStack {
                        Text(store.routines.isEmpty ? "Crea una routine" : "Gestisci le routine")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundStyle(Theme.night)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(Theme.nightSoft, in: RoundedRectangle(cornerRadius: Theme.Radius.control,
                                                                      style: .continuous))
                }
                .buttonStyle(PressableStyle())
                .padding(.top, Theme.Spacing.xs)
            }
            .lumeCard()
        }
        .animation(Theme.spring, value: store.routines)
    }

    private func row(_ routine: Routine) -> some View {
        let active = store.activeRoutine(at: now)?.id == routine.id
        return HStack(spacing: Theme.Spacing.m) {
            icon(routine.symbol, active: active && routine.isEnabled)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(routine.name)
                        .font(.lumeHeadline)
                        .foregroundStyle(routine.isEnabled ? Theme.textPrimary : Theme.textTertiary)
                    if active {
                        Text("in corso")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.night)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Theme.nightSoft, in: Capsule())
                    }
                }
                Text("\(routine.timeRangeText) · \(routine.daysSummary.prefix(1).lowercased() + routine.daysSummary.dropFirst())")
                    .font(.lumeCaption)
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            Spacer(minLength: Theme.Spacing.s)
            Toggle(routine.name, isOn: Binding(
                get: { routine.isEnabled },
                set: { on in
                    Haptics.selection()
                    store.setEnabled(routine.id, on)
                }
            ))
            .labelsHidden()
            .tint(Theme.night)
        }
        .accessibilityElement(children: .combine)
    }

    private func icon(_ symbol: String, active: Bool) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(active ? Theme.surface : Theme.night)
            .frame(width: 36, height: 36)
            .background(active ? Theme.night : Theme.nightSoft, in: Circle())
            .accessibilityHidden(true)
    }
}
