import SwiftUI

/// Foglio "Un altro account": basta un nome, il login si fa poi sul sito.
struct AddAccountSheet: View {
    let platform: Platform

    @ObservedObject private var store = AccountStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @FocusState private var focused: Bool

    private var isFull: Bool { store.accounts(for: platform).count >= AccountStore.maxAccounts }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            HStack(spacing: Theme.Spacing.m) {
                PlatformGlyph(platform: platform, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Un altro account \(platform.title)")
                        .font(.lumeHeadline)
                        .foregroundStyle(Theme.textPrimary)
                    Text(isFull
                         ? "Sei al completo: \(AccountStore.maxAccounts) account."
                         : "Avrà un accesso tutto suo, separato dagli altri.")
                        .font(.lumeCaption)
                        .foregroundStyle(isFull ? Theme.danger : Theme.textSecondary)
                }
            }

            TextField("Come lo chiami? (es. Lavoro)", text: $name)
                .font(.lumeBody)
                .padding(14)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                        .strokeBorder(Theme.border, lineWidth: 1)
                )
                .focused($focused)
                .submitLabel(.done)
                .onSubmit(add)
                .disabled(isFull)

            Button("Aggiungi e accedi", action: add)
                .buttonStyle(PrimaryButtonStyle())
                .disabled(isFull)
                .opacity(isFull ? 0.5 : 1)
        }
        .padding(Theme.Spacing.xl)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.background.ignoresSafeArea())
        .onAppear { focused = !isFull }
    }

    private func add() {
        guard !isFull else { return }
        store.add(named: name, for: platform)
        Haptics.success()
        ToastCenter.shared.show("Accedi con il nuovo account", symbol: "person.badge.plus", haptic: false)
        dismiss()
    }
}

/// Foglio "I tuoi account" di un social: ogni account è una scheda a sé con la sua sessione.
/// Tocca una scheda per usarla dal prossimo avvio, il menu "…" per rinominarla o toglierla,
/// la scheda tratteggiata in fondo per aggiungerne un'altra (fino a 10).
struct AccountsView: View {
    let platform: Platform

    @ObservedObject private var store = AccountStore.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var renaming: SocialAccount?
    @State private var newName = ""
    @State private var deleting: SocialAccount?
    @State private var adding = false
    @State private var addName = ""

    private var accounts: [SocialAccount] { store.accounts(for: platform) }
    private var isFull: Bool { accounts.count >= AccountStore.maxAccounts }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                    header
                    VStack(spacing: Theme.Spacing.s) {
                        ForEach(accounts) { account in
                            card(account)
                                .transition(.opacity)
                        }
                        addCard
                    }
                    footnote
                }
                .padding(.horizontal, 20)
                .padding(.top, Theme.Spacing.s)
                .padding(.bottom, Theme.Spacing.xxl)
            }
            .scrollIndicators(.hidden)
            .lumeScreenBackground()
            .navigationTitle("I tuoi account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fine") { dismiss() }
                }
            }
            .tint(Theme.accent)
            .alert("Nuovo nome", isPresented: Binding(
                get: { renaming != nil }, set: { if !$0 { renaming = nil } }
            )) {
                TextField("Nome", text: $newName)
                Button("Salva") {
                    if let account = renaming {
                        store.rename(account, to: newName, for: platform)
                        Haptics.success()
                    }
                }
                Button("Annulla", role: .cancel) {}
            }
            .alert("Un altro account \(platform.title)", isPresented: $adding) {
                TextField("Come lo chiami? (es. Lavoro)", text: $addName)
                Button("Aggiungi") { add() }
                Button("Annulla", role: .cancel) {}
            } message: {
                Text("Poi accedi dal sito come sempre. Lume lo tiene in uno spazio tutto suo, separato dagli altri.")
            }
            .confirmationDialog(
                "Togliere \"\(deleting?.name ?? "")\" da Lume?",
                isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                titleVisibility: .visible
            ) {
                Button("Togli e cancella l'accesso", role: .destructive) {
                    guard let account = deleting else { return }
                    withAnimation(reduceMotion ? nil : Theme.spring) { store.remove(account, for: platform) }
                    Haptics.warning()
                }
                Button("Annulla", role: .cancel) {}
            } message: {
                Text("Lume dimentica l'accesso salvato su questo telefono. Il tuo account su \(platform.title) resta com'è.")
            }
        }
    }

    // MARK: Intestazione

    private var header: some View {
        HStack(spacing: Theme.Spacing.m) {
            PlatformGlyph(platform: platform, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(platform.title)
                    .font(.lumeTitle)
                    .foregroundStyle(Theme.textPrimary)
                Text("\(accounts.count) di \(AccountStore.maxAccounts) account · ognuno con il suo accesso")
                    .font(.lumeCaption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, Theme.Spacing.s)
        .accessibilityElement(children: .combine)
    }

    // MARK: Account

    private func card(_ account: SocialAccount) -> some View {
        let isActive = store.activeAccount(for: platform) == account
        return HStack(spacing: Theme.Spacing.m) {
            Avatar(name: account.name, platform: platform)

            VStack(alignment: .leading, spacing: 3) {
                Text(account.name)
                    .font(.lumeHeadline)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                if isActive {
                    Label("Si apre questo", systemImage: "sun.max.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.onAccent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Theme.accent, in: Capsule())
                } else {
                    Text(account.isPrimary ? "Il primo account" : "Tocca per usarlo")
                        .font(.lumeCaption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }

            Spacer(minLength: Theme.Spacing.s)

            if !account.isPrimary {
                Menu {
                    Button {
                        newName = account.name
                        renaming = account
                    } label: { Label("Cambia nome", systemImage: "character.cursor.ibeam") }
                    Button(role: .destructive) {
                        deleting = account
                    } label: { Label("Togli da Lume", systemImage: "minus.circle") }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 36, height: 36)
                        .background(Theme.surfaceRaised, in: Circle())
                }
                .accessibilityLabel("Opzioni per \(account.name)")
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.tile, style: .continuous)
                .fill(isActive ? Theme.accentSoft : Theme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.tile, style: .continuous)
                .strokeBorder(isActive ? Theme.accent.opacity(0.6) : Theme.border, lineWidth: isActive ? 1.5 : 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.tile, style: .continuous))
        .onTapGesture {
            guard !isActive else { return }
            Haptics.selection()
            withAnimation(reduceMotion ? nil : Theme.quick) { store.setActive(account, for: platform) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
        .accessibilityHint(isActive ? "" : "Tocca per aprire \(platform.title) con questo account")
    }

    // MARK: Aggiungi

    private var addCard: some View {
        Button {
            Haptics.tap()
            addName = ""
            adding = true
        } label: {
            HStack(spacing: Theme.Spacing.s) {
                Image(systemName: isFull ? "checkmark.seal" : "plus.circle.fill")
                    .font(.system(size: 18, weight: .semibold))
                Text(isFull ? "Sei al completo: \(AccountStore.maxAccounts) account" : "Un altro account")
                    .font(.lumeHeadline)
            }
            .foregroundStyle(isFull ? Theme.textTertiary : Theme.accent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.tile, style: .continuous)
                    .strokeBorder(isFull ? Theme.border : Theme.accent.opacity(0.5),
                                  style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
            )
            .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.tile, style: .continuous))
        }
        .buttonStyle(PressableStyle())
        .disabled(isFull)
    }

    private var footnote: some View {
        Label {
            Text("Lume ricorda un accesso per ogni account, solo su questo telefono. L'account acceso è quello che trovi aprendo \(platform.title).")
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "leaf")
                .foregroundStyle(Theme.accent)
        }
        .font(.lumeCaption)
        .foregroundStyle(Theme.textSecondary)
        .padding(.horizontal, 4)
    }

    private func add() {
        guard !isFull else { return }
        withAnimation(reduceMotion ? nil : Theme.spring) { store.add(named: addName, for: platform) }
        Haptics.success()
        ToastCenter.shared.show("Accedi con il nuovo account", symbol: "person.badge.plus", haptic: false)
    }
}

/// Avatar tondo con le iniziali, nel colore del social.
private struct Avatar: View {
    let name: String
    let platform: Platform

    var body: some View {
        Circle()
            .fill(platform.brandGradient)
            .frame(width: 44, height: 44)
            .overlay {
                Text(HomeText.initials(name))
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(platform.glyphColor)
                    .minimumScaleFactor(0.7)
            }
            .accessibilityHidden(true)
    }
}
