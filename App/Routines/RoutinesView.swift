import SwiftUI

/// Impostazioni → Routine: elenco e modifica delle fasce orarie.
struct RoutinesView: View {
    @ObservedObject private var store = RoutineStore.shared
    @State private var editing: RoutineDraft?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                Text("Nelle fasce che scegli, i social si chiudono con una schermata calma. Se ti serve davvero, puoi sempre chiedere ancora 5 minuti.")
                    .font(.lumeBody)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                if store.routines.isEmpty {
                    emptyState
                } else {
                    SectionLabel("Le tue routine")
                        .padding(.top, Theme.Spacing.s)
                    ForEach(store.routines) { routine in
                        RoutineCard(routine: routine,
                                    isActiveNow: store.activeRoutine()?.id == routine.id) {
                            editing = RoutineDraft(routine: routine, isNew: false)
                        }
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    }
                }

                newRoutineMenu
                    .padding(.top, Theme.Spacing.s)

                Label("Le routine restano solo su questo telefono.", systemImage: "lock.fill")
                    .font(.lumeCaption)
                    .foregroundStyle(Theme.textTertiary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, Theme.Spacing.s)
            }
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.vertical, Theme.Spacing.l)
            .animation(Theme.spring, value: store.routines)
        }
        .lumeScreenBackground()
        .navigationTitle("Routine")
        .sheet(item: $editing) { draft in
            RoutineEditor(draft: draft)
        }
    }

    private var emptyState: some View {
        VStack(spacing: Theme.Spacing.m) {
            ZStack {
                Circle().fill(Theme.nightSoft).frame(width: 84, height: 84)
                Image(systemName: "moon.zzz.fill")
                    .font(.system(size: 34, weight: .medium))
                    .foregroundStyle(Theme.night)
            }
            .accessibilityHidden(true)
            Text("Nessuna routine")
                .font(.lumeTitle)
                .foregroundStyle(Theme.textPrimary)
            Text("Una pausa a orari fissi aiuta a staccare senza pensarci. Inizia dalla notte: è quella che fa più differenza.")
                .font(.lumeBody)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.Spacing.xl)
        .lumeCard()
    }

    private var newRoutineMenu: some View {
        Menu {
            Section("Modelli") {
                ForEach(Routine.templates()) { template in
                    Button {
                        open(template)
                    } label: {
                        Label("\(template.name) · \(template.timeRangeText), \(template.daysSummary.lowercasedFirst)",
                              systemImage: template.symbol)
                    }
                }
            }
            Button {
                open(.blank())
            } label: {
                Label("Vuota", systemImage: "plus")
            }
        } label: {
            Label("Nuova routine", systemImage: "plus")
        }
        .buttonStyle(PrimaryButtonStyle(color: Theme.night, foreground: .white))
        .simultaneousGesture(TapGesture().onEnded { Haptics.tap() })
    }

    private func open(_ routine: Routine) {
        editing = RoutineDraft(routine: routine, isNew: true)
    }
}

/// Una routine in modifica nel foglio, nuova o esistente.
struct RoutineDraft: Identifiable {
    var routine: Routine
    var isNew: Bool
    var id: UUID { routine.id }
}

// MARK: - Scheda

private struct RoutineCard: View {
    let routine: Routine
    let isActiveNow: Bool
    let onTap: () -> Void

    @ObservedObject private var store = RoutineStore.shared

    var body: some View {
        HStack(spacing: Theme.Spacing.m) {
            Button(action: onTap) {
                HStack(spacing: Theme.Spacing.m) {
                    RoutineSymbolTile(symbol: routine.symbol, dimmed: !routine.isEnabled)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: Theme.Spacing.s) {
                            Text(routine.name.isEmpty ? "Senza nome" : routine.name)
                                .font(.lumeHeadline)
                                .foregroundStyle(Theme.textPrimary)
                            if isActiveNow {
                                Text("In corso")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(Theme.night)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(Theme.nightSoft, in: Capsule())
                            }
                        }
                        Text(routine.timeRangeText)
                            .font(.system(size: 15, weight: .medium, design: .rounded).monospacedDigit())
                            .foregroundStyle(routine.isEnabled ? Theme.night : Theme.textSecondary)
                        Text(routine.daysSummary)
                            .font(.lumeCaption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("\(routine.name), \(routine.timeRangeText), \(routine.daysSummary)")
            .accessibilityHint("Modifica la routine")

            Toggle("Attiva", isOn: Binding(
                get: { routine.isEnabled },
                set: { newValue in
                    Haptics.selection()
                    withAnimation(Theme.spring) { store.setEnabled(routine.id, newValue) }
                }
            ))
            .labelsHidden()
            .tint(Theme.night)
            .accessibilityLabel("\(routine.name) attiva")
        }
        .lumeCard(padding: 16)
    }
}

/// Tessera con il simbolo della routine.
private struct RoutineSymbolTile: View {
    let symbol: String
    var dimmed = false
    var size: CGFloat = 48

    var body: some View {
        RoundedRectangle(cornerRadius: Theme.Radius.tile, style: .continuous)
            .fill(dimmed ? Theme.surfaceRaised : Theme.nightSoft)
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.42, weight: .semibold))
                    .foregroundStyle(dimmed ? Theme.textTertiary : Theme.night)
                    .symbolRenderingMode(.hierarchical)
            }
            .accessibilityHidden(true)
    }
}

// MARK: - Editor

private struct RoutineEditor: View {
    let isNew: Bool
    @State private var routine: Routine
    @State private var confirmDelete = false
    @Environment(\.dismiss) private var dismiss
    @FocusState private var nameFocused: Bool

    static let symbols = [
        "moon.stars.fill", "bed.double.fill", "sunrise.fill", "leaf.fill",
        "book.fill", "brain.head.profile", "fork.knife", "cup.and.saucer.fill",
    ]

    init(draft: RoutineDraft) {
        isNew = draft.isNew
        _routine = State(initialValue: draft.routine)
    }

    private var trimmedName: String { routine.name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var canSave: Bool { !trimmedName.isEmpty && !routine.weekdays.isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                    header
                    nameSection
                    symbolSection
                    timeSection
                    daysSection
                    if !isNew { deleteButton }
                }
                .padding(Theme.Spacing.l)
            }
            .scrollDismissesKeyboard(.interactively)
            .lumeScreenBackground()
            .navigationTitle(isNew ? "Nuova routine" : "Modifica routine")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annulla") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isNew ? "Aggiungi" : "Salva") { save() }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
            .confirmationDialog("Eliminare “\(trimmedName.isEmpty ? "questa routine" : trimmedName)”?",
                                isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Elimina routine", role: .destructive) {
                    Haptics.warning()
                    RoutineStore.shared.delete(routine.id)
                    dismiss()
                }
                Button("Annulla", role: .cancel) {}
            } message: {
                Text("Potrai sempre crearne una nuova dai modelli.")
            }
        }
        .tint(Theme.night)
        .presentationDragIndicator(.visible)
        .onAppear { if isNew && routine.name.isEmpty { nameFocused = true } }
    }

    // Anteprima viva di quello che si sta creando.
    private var header: some View {
        HStack(spacing: Theme.Spacing.m) {
            RoutineSymbolTile(symbol: routine.symbol, size: 56)
            VStack(alignment: .leading, spacing: 3) {
                Text(trimmedName.isEmpty ? "Nuova routine" : trimmedName)
                    .font(.lumeTitle)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text("\(routine.timeRangeText) · \(routine.daysSummary)")
                    .font(.system(size: 15, weight: .medium, design: .rounded).monospacedDigit())
                    .foregroundStyle(Theme.night)
            }
        }
        .animation(Theme.quick, value: routine)
    }

    private var nameSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            SectionLabel("Nome")
            TextField("Es. Notte, Studio, Cena", text: $routine.name)
                .font(.lumeHeadline)
                .focused($nameFocused)
                .submitLabel(.done)
                .textInputAutocapitalization(.sentences)
                .padding(.horizontal, Theme.Spacing.l)
                .frame(minHeight: 52)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                    .strokeBorder(nameFocused ? Theme.night.opacity(0.5) : Theme.border, lineWidth: 1))
        }
    }

    private var symbolSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            SectionLabel("Simbolo")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Theme.Spacing.s), count: 4),
                      spacing: Theme.Spacing.s) {
                ForEach(Self.symbols, id: \.self) { symbol in
                    let selected = routine.symbol == symbol
                    Button {
                        Haptics.selection()
                        withAnimation(Theme.quick) { routine.symbol = symbol }
                    } label: {
                        Image(systemName: symbol)
                            .font(.system(size: 22, weight: .semibold))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(selected ? Theme.night : Theme.textSecondary)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .background(selected ? Theme.nightSoft : Theme.surface,
                                        in: RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                                .strokeBorder(selected ? Theme.night.opacity(0.6) : Theme.border,
                                              lineWidth: selected ? 1.5 : 1))
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel(symbol)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }

    private var timeSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            SectionLabel("Orario")
            VStack(spacing: 0) {
                timeRow("Inizio", minutes: $routine.startMinutes)
                Divider().overlay(Theme.border)
                timeRow("Fine", minutes: $routine.endMinutes)
            }
            .lumeCard(padding: 0)
            Text(timeFootnote)
                .font(.lumeCaption)
                .foregroundStyle(Theme.textSecondary)
                .padding(.horizontal, Theme.Spacing.xs)
                .animation(Theme.quick, value: routine.startMinutes)
        }
    }

    private var timeFootnote: String {
        if routine.startMinutes == routine.endMinutes {
            return "Inizio e fine coincidono: la routine dura tutto il giorno."
        }
        let crosses = routine.endMinutes < routine.startMinutes
        return "Dura \(routine.durationText)" + (crosses ? ", finisce il giorno dopo." : ".")
    }

    private func timeRow(_ title: String, minutes: Binding<Int>) -> some View {
        HStack {
            Text(title)
                .font(.lumeHeadline)
                .foregroundStyle(Theme.textPrimary)
            Spacer()
            DatePicker(title, selection: Self.dateBinding(minutes), displayedComponents: .hourAndMinute)
                .labelsHidden()
                .environment(\.locale, Locale(identifier: "it_IT"))
        }
        .padding(.horizontal, Theme.Spacing.l)
        .padding(.vertical, Theme.Spacing.s)
    }

    private var daysSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            SectionLabel("Giorni")
            HStack(spacing: Theme.Spacing.s) {
                ForEach(Routine.mondayFirst, id: \.self) { day in
                    let on = routine.weekdays.contains(day)
                    Button {
                        Haptics.selection()
                        withAnimation(Theme.quick) {
                            if on { routine.weekdays.remove(day) } else { routine.weekdays.insert(day) }
                        }
                    } label: {
                        Text(Routine.dayInitials[day] ?? "")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(on ? Color.white : Theme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .aspectRatio(1, contentMode: .fit)
                            .background(Circle().fill(on ? Theme.night : Theme.surface))
                            .overlay(Circle().strokeBorder(on ? Color.clear : Theme.border, lineWidth: 1))
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel(Routine.fullDayNames[day] ?? "")
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            HStack(spacing: Theme.Spacing.s) {
                presetChip("Ogni giorno", Routine.everyDay)
                presetChip("Lun–Ven", Routine.workdays)
                presetChip("Weekend", Routine.weekend)
            }
            if routine.weekdays.isEmpty {
                Text("Scegli almeno un giorno.")
                    .font(.lumeCaption)
                    .foregroundStyle(Theme.danger)
            } else {
                Text("Conta il giorno in cui inizia: una notte che parte venerdì vale anche sabato mattina.")
                    .font(.lumeCaption)
                    .foregroundStyle(Theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func presetChip(_ title: String, _ days: Set<Int>) -> some View {
        let selected = routine.weekdays == days
        return Button {
            Haptics.selection()
            withAnimation(Theme.quick) { routine.weekdays = days }
        } label: {
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(selected ? Theme.night : Theme.textSecondary)
                .padding(.horizontal, Theme.Spacing.m)
                .padding(.vertical, 6)
                .background(selected ? Theme.nightSoft : Theme.surfaceRaised, in: Capsule())
        }
        .buttonStyle(PressableStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var deleteButton: some View {
        Button(role: .destructive) {
            confirmDelete = true
        } label: {
            Label("Elimina routine", systemImage: "trash")
                .font(.lumeHeadline)
                .foregroundStyle(Theme.danger)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(Theme.surface, in: Capsule())
                .overlay(Capsule().strokeBorder(Theme.border))
        }
        .buttonStyle(PressableStyle())
        .padding(.top, Theme.Spacing.s)
    }

    private func save() {
        var saved = routine
        saved.name = trimmedName
        if isNew { saved.isEnabled = true }
        RoutineStore.shared.upsert(saved)
        Haptics.success()
        dismiss()
    }

    /// Minuti dalla mezzanotte ⇄ Date di oggi, per il DatePicker.
    private static func dateBinding(_ minutes: Binding<Int>) -> Binding<Date> {
        Binding(
            get: {
                let m = minutes.wrappedValue
                return Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: .now) ?? .now
            },
            set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                minutes.wrappedValue = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            }
        )
    }
}

private extension String {
    var lowercasedFirst: String { prefix(1).lowercased() + dropFirst() }
}

#Preview {
    NavigationStack { RoutinesView() }
}
