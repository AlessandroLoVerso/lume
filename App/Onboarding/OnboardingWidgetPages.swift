import SwiftUI
import WidgetKit

// MARK: - Controllo del widget

/// C'è il widget lanciatore sulla schermata Home? (tipo "LumeLauncher", in Extensions/LiveActivity)
enum LauncherWidgetCheck {
    static let kind = "LumeLauncher"

    static func isInstalled() async -> Bool {
        await withCheckedContinuation { continuation in
            WidgetCenter.shared.getCurrentConfigurations { result in
                let found = (try? result.get())?.contains { $0.kind == kind } ?? false
                continuation.resume(returning: found)
            }
        }
    }
}

// MARK: - Collega le tue app

struct PairingPage: View {
    var onNext: () -> Void

    var body: some View {
        OnboardingPage {
            OnboardingHeader(title: "Collega le tue app",
                             subtitle: "Un collegamento per app: quando la apri per abitudine, Lume sa già quale social accendere.")
            AppPairingView()
        } footer: {
            Button(action: onNext) { ContinueLabel() }
                .buttonStyle(PrimaryButtonStyle())
        }
    }
}

// MARK: - La porta di Lume

/// Il widget non dentro un telefono finto ma "acceso" su un alone di luce, con le foglie intorno.
struct StartPointPage: View {
    let platforms: [Platform]
    var onNext: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    @State private var glow = false

    var body: some View {
        OnboardingPage {
            OnboardingHeader(title: "Entra sempre da Lume",
                             subtitle: "Un piccolo pannello sulla schermata Home: tocchi un social e lo trovi già alleggerito.")

            ZStack {
                RadialGradient(colors: [Theme.accent.opacity(glow ? 0.38 : 0.24), Theme.accent.opacity(0)],
                               center: .center, startRadius: 10, endRadius: 190)
                    .frame(height: 330)
                ForEach(Array(leaves.enumerated()), id: \.offset) { index, leaf in
                    Image(systemName: "leaf.fill")
                        .font(.system(size: leaf.size))
                        .foregroundStyle(Theme.accent.opacity(0.55))
                        .rotationEffect(.degrees(leaf.angle + (glow ? 8 : -4)))
                        .offset(x: leaf.x, y: leaf.y + (appeared ? 0 : 20))
                        .opacity(appeared ? 1 : 0)
                        .animation(Theme.spring.delay(0.2 + Double(index) * 0.07), value: appeared)
                }
                WidgetPreview(platforms: platforms, style: .large)
                    .frame(width: 230)
                    .rotationEffect(.degrees(appeared ? -3 : 0))
                    .shadow(color: Theme.accent.opacity(0.35), radius: glow ? 28 : 16, y: 10)
                    .scaleEffect(appeared ? 1 : 0.85)
                    .opacity(appeared ? 1 : 0)
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement()
            .accessibilityLabel("Il widget di Lume con i tuoi social e il pulsante Incolla un link")

            OnboardingNote(symbol: "doc.on.clipboard",
                           text: "Ti hanno mandato un post o un video? Copialo, tocca «Incolla un link» e si apre nel social giusto, filtrato.",
                           tint: Theme.accent,
                           background: Theme.accentSoft)
        } footer: {
            Button(action: onNext) { ContinueLabel(title: "Mettilo sulla Home") }
                .buttonStyle(PrimaryButtonStyle())
        }
        .onAppear {
            withAnimation(Theme.spring.delay(0.1)) { appeared = true }
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) { glow = true }
        }
    }

    private var leaves: [(x: CGFloat, y: CGFloat, size: CGFloat, angle: Double)] {
        [(-138, -110, 22, -30), (132, -96, 16, 40), (146, 92, 24, 120), (-128, 118, 14, -140), (-150, 10, 12, 10)]
    }
}

// MARK: - Lume nella schermata Home

struct WidgetPage: View {
    let platforms: [Platform]
    /// Chiamata una volta sola: true se il widget è sulla schermata Home.
    var onDone: (_ added: Bool) -> Void

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var step = 0
    @State private var checking = false
    @State private var alreadyAdded = false
    @State private var askConfirm = false
    @State private var finished = false

    private let steps = [
        "Tieni premuto su uno spazio vuoto della schermata Home",
        WidgetSteps.openGallery,
        "Cerca Lume",
        "Scegli la misura e tocca Aggiungi widget",
    ]

    var body: some View {
        OnboardingPage {
            OnboardingHeader(title: "Lume nella schermata Home",
                             subtitle: "Quattro gesti e il widget sta accanto alle tue app. Quando torni, Lume se ne accorge da solo.")

            HomeScreenScene {
                WidgetTutorialScreen(step: step, platforms: platforms, reduceMotion: reduceMotion)
            }
            .accessibilityHidden(true)

            VStack(spacing: Theme.Spacing.s) {
                ForEach(steps.indices, id: \.self) { index in
                    stepRow(index)
                }
            }

            if let note = WidgetSteps.smallWidgetNote {
                OnboardingNote(symbol: "info.circle",
                               text: note,
                               tint: Theme.accent,
                               background: Theme.accentSoft)
            }

            if alreadyAdded {
                OnboardingNote(symbol: "checkmark.circle.fill",
                               text: "Il widget è già sulla schermata Home.",
                               tint: Theme.success,
                               background: Theme.success.opacity(0.12))
                    .transition(.scale(scale: 0.95).combined(with: .opacity))
            }
        } footer: {
            Button(action: confirm) {
                if checking {
                    ProgressView().tint(Theme.onAccent)
                } else {
                    Text(alreadyAdded ? "Continua" : "Fatto, è sulla Home")
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(checking)
            QuietButton("Lo metto dopo") {
                Haptics.tap()
                finish(alreadyAdded)
            }
        }
        .animation(Theme.spring, value: step)
        .animation(Theme.spring, value: alreadyAdded)
        .alert("Il widget non si vede ancora", isPresented: $askConfirm) {
            Button("Riprovo", role: .cancel) {}
            Button("Vado avanti") { finish(false) }
        } message: {
            Text("Tieni premuto sulla schermata Home, \(WidgetSteps.openGalleryShort) e cerca Lume. A volte iOS impiega qualche secondo a mostrarlo.")
        }
        .task {
            alreadyAdded = await LauncherWidgetCheck.isInstalled()
        }
        .task(id: step) {
            // I passaggi avanzano da soli; un tocco sui puntini riparte da lì.
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            withAnimation(Theme.spring) { step = (step + 1) % steps.count }
        }
        .onChange(of: scenePhase) { _, phase in
            // Tornando dalla schermata Home: se il widget c'è, si va avanti da soli.
            guard phase == .active, !finished else { return }
            Task { @MainActor in
                if await LauncherWidgetCheck.isInstalled() {
                    Haptics.success()
                    finish(true)
                }
            }
        }
    }

    /// Un passaggio della lista: numero, testo, evidenziato quando è quello disegnato sopra.
    private func stepRow(_ index: Int) -> some View {
        let current = index == step
        return Button {
            Haptics.selection()
            withAnimation(Theme.spring) { step = index }
        } label: {
            HStack(spacing: Theme.Spacing.m) {
                Text("\(index + 1)")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(current ? Theme.onAccent : Theme.textSecondary)
                    .frame(width: 26, height: 26)
                    .background(current ? Theme.accent : Theme.surfaceRaised, in: Circle())
                Text(steps[index])
                    .font(.system(size: 15, weight: current ? .semibold : .regular))
                    .foregroundStyle(current ? Theme.textPrimary : Theme.textSecondary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(current ? Theme.accentSoft : .clear,
                        in: RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Passaggio \(index + 1) di \(steps.count): \(steps[index])")
        .accessibilityAddTraits(current ? .isSelected : [])
    }

    private func confirm() {
        Haptics.tap()
        checking = true
        Task { @MainActor in
            let found = await LauncherWidgetCheck.isInstalled()
            checking = false
            if found {
                Haptics.success()
                finish(true)
            } else {
                Haptics.warning()
                askConfirm = true
            }
        }
    }

    private func finish(_ added: Bool) {
        guard !finished else { return }
        finished = true
        onDone(added)
    }
}

/// Testi che cambiano tra iOS 17 ("+" in alto a sinistra) e iOS 18 (Modifica → Aggiungi widget).
private enum WidgetSteps {
    static var openGallery: String {
        if #available(iOS 18, *) { return "Tocca Modifica, poi Aggiungi widget" }
        return "Tocca + in alto a sinistra"
    }

    static var openGalleryShort: String {
        if #available(iOS 18, *) { return "tocca Modifica → Aggiungi widget" }
        return "tocca + in alto a sinistra"
    }

    /// Il pulsante in alto a sinistra della schermata Home in modifica.
    static var editButton: String {
        if #available(iOS 18, *) { return "Modifica" }
        return "+"
    }

    /// Solo da iOS 18 "Modifica" apre un menu con "Aggiungi widget".
    static var hasEditMenu: Bool {
        if #available(iOS 18, *) { return true }
        return false
    }

    /// Su iOS 17 il widget piccolo non distingue i tocchi sulle icone.
    static var smallWidgetNote: String? {
        if #available(iOS 18, *) { return nil }
        return "Su iOS 17 il widget piccolo apre il primo social con qualsiasi tocco: per scegliere usa il medio o il grande."
    }
}

/// I 4 passaggi disegnati nella scena della schermata Home.
private struct WidgetTutorialScreen: View {
    let step: Int
    let platforms: [Platform]
    let reduceMotion: Bool

    @State private var jiggle = false
    @State private var pulse = false

    var body: some View {
        ZStack(alignment: .top) {
            // Schermata Home (in modifica dal passaggio 1).
            VStack(spacing: 12) {
                HStack {
                    editPill(WidgetSteps.editButton, highlighted: step == 1)
                    Spacer()
                    editPill("Fine", highlighted: false)
                }
                .opacity(step >= 1 ? 1 : 0)
                MockAppGrid(rows: 3)
                    .rotationEffect(.degrees(step >= 1 && jiggle && !reduceMotion ? 1.2 : 0))
                Spacer(minLength: 0)
            }

            if step == 0 {
                Circle()
                    .fill(Color.white.opacity(0.35))
                    .frame(width: 34, height: 34)
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.7), lineWidth: 2))
                    .scaleEffect(pulse ? 1.25 : 0.85)
                    .padding(.top, 170)
                    .transition(.opacity)
            }

            if step == 1, WidgetSteps.hasEditMenu {
                VStack(alignment: .leading, spacing: 0) {
                    menuRow("Aggiungi widget", symbol: "plus.square.on.square", highlighted: true)
                    Divider().overlay(Color.white.opacity(0.1))
                    menuRow("Modifica pagine", symbol: "square.grid.3x3", highlighted: false)
                }
                .frame(width: 148)
                .background(Color(hex: 0x2C2A28), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 34)
                .transition(.scale(scale: 0.8, anchor: .topLeading).combined(with: .opacity))
            }

            if step >= 2 {
                sheet
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(Theme.spring, value: step)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.14).repeatForever(autoreverses: true)) { jiggle = true }
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) { pulse = true }
        }
    }

    private var sheet: some View {
        VStack(spacing: 12) {
            Capsule().fill(Color.white.opacity(0.3)).frame(width: 34, height: 4)
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").font(.system(size: 11, weight: .semibold))
                Text("Lume").font(.system(size: 12, weight: .medium))
                Spacer()
            }
            .foregroundStyle(.white.opacity(0.85))
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(Theme.accent.opacity(step == 2 ? 0.9 : 0), lineWidth: 1.5))

            if step == 2 {
                HStack(spacing: 10) {
                    LumeLogo(size: 22, animated: false)
                        .frame(width: 30, height: 30)
                        .background(Color(hex: 0x1C1712), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .clipped()
                    Text("Lume")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                    Spacer()
                }
                .padding(8)
                .background(Theme.accent.opacity(0.18), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .transition(.opacity)
            } else {
                VStack(spacing: 10) {
                    WidgetPreview(platforms: platforms, style: .medium)
                    HStack(spacing: 4) {
                        ForEach(0..<3) { index in
                            Circle().fill(Color.white.opacity(index == 1 ? 0.8 : 0.3)).frame(width: 5, height: 5)
                        }
                    }
                    Text("Aggiungi widget")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 30)
                        .background(Color(hex: 0x0A84FF), in: Capsule())
                        .scaleEffect(pulse && !reduceMotion ? 1.04 : 1)
                }
                .transition(.opacity)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .frame(height: 236)
        .background(Color(hex: 0x1E1C1A), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .frame(maxHeight: .infinity, alignment: .bottom)
        .padding(.horizontal, -6)
        .padding(.bottom, -14)
    }

    private func editPill(_ title: String, highlighted: Bool) -> some View {
        Text(title)
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .frame(height: 22)
            .background(highlighted ? Theme.accent : Color.white.opacity(0.2), in: Capsule())
    }

    private func menuRow(_ title: String, symbol: String, highlighted: Bool) -> some View {
        HStack {
            Text(title).font(.system(size: 11, weight: .medium))
            Spacer()
            Image(systemName: symbol).font(.system(size: 10))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 10)
        .frame(height: 30)
        .background(highlighted ? Theme.accent.opacity(0.35) : .clear)
    }
}

// MARK: - Scena della schermata Home

/// Un ritaglio della schermata Home, senza cornice di telefono: una finestra calda e arrotondata,
/// con l'alone ambra di Lume in alto.
struct HomeScreenScene<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 14)
            .frame(maxWidth: 320)
            .frame(height: 330)
            .background {
                ZStack {
                    LinearGradient(colors: [Color(hex: 0x3A2814), Color(hex: 0x1A140E)],
                                   startPoint: .top, endPoint: .bottom)
                    RadialGradient(colors: [Color(hex: 0xFFB547).opacity(0.28), .clear],
                                   center: .init(x: 0.85, y: 0), startRadius: 0, endRadius: 220)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(Theme.accent.opacity(0.25), lineWidth: 1))
            .shadow(color: Theme.accent.opacity(0.18), radius: 20, y: 10)
            .frame(maxWidth: .infinity)
            .environment(\.colorScheme, .dark)
    }
}

/// Icone generiche della schermata Home, per fare contesto.
private struct MockAppGrid: View {
    let rows: Int

    var body: some View {
        VStack(spacing: 14) {
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<4, id: \.self) { column in
                        VStack(spacing: 4) {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.white.opacity(0.08 + Double((row + column) % 3) * 0.04))
                                .frame(width: 38, height: 38)
                            Capsule().fill(Color.white.opacity(0.14)).frame(width: 24, height: 4)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }
}

/// Anteprima del widget lanciatore (stesso aspetto di Extensions/LiveActivity/LauncherWidget.swift).
struct WidgetPreview: View {
    enum Style { case medium, large }

    let platforms: [Platform]
    let style: Style

    private var shown: [Platform] {
        Array((platforms.isEmpty ? [.instagram, .youtube, .x] : platforms).prefix(6))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: style == .large ? 12 : 8) {
            HStack(spacing: 4) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xFFB547))
                Text("Lume")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            if style == .large {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 10) {
                    ForEach(shown) { tile($0, size: 38) }
                }
                pill
            } else {
                HStack(alignment: .top, spacing: 2) {
                    ForEach(shown) { tile($0, size: shown.count > 4 ? 26 : 30).frame(maxWidth: .infinity) }
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                LinearGradient(colors: [Color(hex: 0x2A2118), Color(hex: 0x14110E)], startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [Color(hex: 0xFFB547).opacity(0.22), .clear],
                               center: .init(x: 0.15, y: 0), startRadius: 0, endRadius: 140)
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.white.opacity(0.08)))
    }

    private func tile(_ platform: Platform, size: CGFloat) -> some View {
        VStack(spacing: 3) {
            PlatformGlyph(platform: platform, size: size)
            Text(platform.title)
                .font(.system(size: 8.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    private var pill: some View {
        HStack(spacing: 5) {
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(Color(hex: 0xFFB547))
            Text("Incolla un link")
                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, minHeight: 28)
        .background(Color.white.opacity(0.12), in: Capsule())
    }
}
