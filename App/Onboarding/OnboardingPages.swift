import SwiftUI

// MARK: - 1. Benvenuto

struct WelcomePage: View {
    @Binding var name: String
    var onNext: () -> Void

    @FocusState private var nameFocused: Bool
    @State private var appeared = false

    var body: some View {
        OnboardingPage {
            VStack(spacing: Theme.Spacing.m) {
                LumeLogo(size: 84)
                    .frame(height: 150)
                    .scaleEffect(appeared ? 1 : 0.6)
                    .opacity(appeared ? 1 : 0)
                Text("Lume")
                    .font(.lumeLargeTitle)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("I tuoi social, senza il loop.")
                    .font(.system(size: 19, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, Theme.Spacing.s)

            VStack(spacing: Theme.Spacing.l) {
                ForEach(Array(promises.enumerated()), id: \.offset) { index, promise in
                    OnboardingRow(symbol: promise.symbol, tint: promise.tint,
                                  title: promise.title, detail: promise.detail)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 14)
                        .animation(Theme.spring.delay(0.15 + Double(index) * 0.08), value: appeared)
                }
            }
            .lumeCard()

            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                SectionLabel("Come ti chiami?")
                TextField("", text: $name,
                          prompt: Text("Il tuo nome (facoltativo)").foregroundStyle(Theme.textTertiary))
                    .font(.lumeHeadline)
                    .foregroundStyle(Theme.textPrimary)
                    .tint(Theme.accent)
                    .textContentType(.givenName)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.continue)
                    .focused($nameFocused)
                    .onSubmit(onNext)
                    .padding(.horizontal, Theme.Spacing.l)
                    .frame(height: 54)
                    .background(Theme.surface,
                                in: RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                            .strokeBorder(nameFocused ? Theme.accent : Theme.border,
                                          lineWidth: nameFocused ? 1.5 : 1)
                    )
                    .animation(Theme.quick, value: nameFocused)
                    .accessibilityLabel("Come ti chiami?")
                Text("Serve solo per salutarti. Resta sul telefono.")
                    .font(.lumeCaption)
                    .foregroundStyle(Theme.textTertiary)
            }
        } footer: {
            Button {
                nameFocused = false
                onNext()
            } label: {
                ContinueLabel(title: "Iniziamo")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .onAppear {
            withAnimation(Theme.spring.delay(0.05)) { appeared = true }
        }
    }

    private struct Promise {
        let symbol: String
        let tint: Color
        let title: String
        let detail: String
    }

    private var promises: [Promise] {
        [
            Promise(symbol: "bubble.left.and.bubble.right.fill", tint: Theme.accent,
                    title: "Messaggi e profili sì, Reels e Shorts no",
                    detail: "Tieni le persone, lascia andare lo scorrimento infinito."),
            Promise(symbol: "lock.fill", tint: Theme.success,
                    title: "Niente account, niente server",
                    detail: "I tuoi dati restano sul telefono."),
            Promise(symbol: "chevron.left.forwardslash.chevron.right", tint: Theme.night,
                    title: "Open source",
                    detail: "Il codice è pubblico: chiunque può controllarlo."),
        ]
    }
}

// MARK: - 2. Social

struct PlatformsPage: View {
    @Binding var selected: [Platform]
    var onNext: () -> Void

    @State private var minimumNudge = 0

    var body: some View {
        OnboardingPage {
            OnboardingHeader(title: "Scegli i tuoi social",
                             subtitle: "Li apri dentro Lume, senza le parti fatte per tenerti incollato.")

            OnboardingNote(symbol: "square.grid.2x2.fill",
                           text: "L'ordine conta: è quello in cui li trovi nella Home e nel widget.",
                           tint: Theme.accent,
                           background: Theme.accentSoft)

            VStack(spacing: Theme.Spacing.m) {
                ForEach(Platform.allCases) { platform in
                    PlatformTile(platform: platform,
                                 order: selected.firstIndex(of: platform)) {
                        toggle(platform)
                    }
                }
            }

            Text("Serve almeno un social. Puoi cambiarli quando vuoi dalla scheda Tu.")
                .font(.lumeCaption)
                .foregroundStyle(minimumNudge > 0 ? Theme.accent : Theme.textTertiary)
                .multilineTextAlignment(.center)
                .modifier(ShakeEffect(shakes: CGFloat(minimumNudge)))
                .animation(.default, value: minimumNudge)
        } footer: {
            Button(action: onNext) { ContinueLabel() }
                .buttonStyle(PrimaryButtonStyle())
        }
    }

    private func toggle(_ platform: Platform) {
        if let index = selected.firstIndex(of: platform) {
            guard selected.count > 1 else {
                Haptics.warning()
                minimumNudge += 1
                return
            }
            Haptics.selection()
            withAnimation(Theme.spring) { _ = selected.remove(at: index) }
        } else {
            Haptics.selection()
            withAnimation(Theme.spring) { selected.append(platform) }
        }
    }
}

private struct PlatformTile: View {
    let platform: Platform
    /// Posizione nella scelta (0 = primo), nil se non scelto.
    let order: Int?
    let action: () -> Void

    private var isOn: Bool { order != nil }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                PlatformGlyph(platform: platform, size: 46)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(platform.title)
                            .font(.lumeHeadline)
                            .foregroundStyle(Theme.textPrimary)
                        if platform.isExperimental {
                            OnboardingBadge(text: "Sperimentale", foreground: Theme.night, background: Theme.nightSoft)
                        }
                    }
                    Text(platform.keeps)
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: Theme.Spacing.s)
                indicator
            }
            .padding(14)
            .background(isOn ? Theme.accentSoft : Theme.surface,
                        in: RoundedRectangle(cornerRadius: Theme.Radius.tile + 4, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.tile + 4, style: .continuous)
                    .strokeBorder(isOn ? Theme.accent : Theme.border, lineWidth: isOn ? 2 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.tile + 4, style: .continuous))
        }
        .buttonStyle(PressableStyle())
        .animation(Theme.spring, value: order)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }

    private var indicator: some View {
        ZStack {
            Circle()
                .strokeBorder(Theme.border, lineWidth: 2)
                .opacity(isOn ? 0 : 1)
            if let order {
                Circle().fill(Theme.accent)
                Text("\(order + 1)")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.onAccent)
                    .contentTransition(.numericText())
            }
        }
        .frame(width: 28, height: 28)
        .transition(.scale)
    }

    private var accessibilityText: String {
        var parts = [platform.title]
        if platform.isExperimental { parts.append("sperimentale") }
        parts.append(platform.keeps)
        if let order { parts.append("posizione \(order + 1)") }
        return parts.joined(separator: ", ")
    }
}

/// Piccolo scuotimento orizzontale, per dire "non si può" senza un errore.
struct ShakeEffect: GeometryEffect {
    var shakes: CGFloat
    var animatableData: CGFloat {
        get { shakes }
        set { shakes = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 6 * sin(shakes * .pi * 4), y: 0))
    }
}

// MARK: - 3. Modalità notte

struct NightPage: View {
    @Binding var nightOn: Bool
    var onNext: () -> Void

    @State private var twinkle = false

    var body: some View {
        OnboardingPage {
            illustration
                .padding(.top, Theme.Spacing.s)

            OnboardingHeader(title: "Modalità notte",
                             subtitle: "La sera è quando il loop morde di più. Lume può chiudere i social mentre dormi, con una schermata calma.")

            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                Toggle(isOn: $nightOn) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Chiudi i social dalle 23 alle 7")
                            .font(.lumeHeadline)
                            .foregroundStyle(Theme.textPrimary)
                        Text("Ogni notte, tutti i giorni")
                            .font(.system(size: 14))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .tint(Theme.night)

                HStack(spacing: Theme.Spacing.s) {
                    timeChip("23:00", symbol: "moon.fill")
                    Capsule()
                        .fill(nightOn ? Theme.night.opacity(0.5) : Theme.border)
                        .frame(height: 3)
                    timeChip("07:00", symbol: "sunrise.fill")
                }
                .opacity(nightOn ? 1 : 0.5)
                .accessibilityHidden(true)
            }
            .lumeCard()
            .animation(Theme.spring, value: nightOn)

            OnboardingNote(symbol: "slider.horizontal.3",
                           text: "Orari e giorni li cambi quando vuoi in Benessere → Routine.")
        } footer: {
            Button(action: onNext) { ContinueLabel() }
                .buttonStyle(PrimaryButtonStyle())
        }
        .onChange(of: nightOn) { _, _ in Haptics.selection() }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { twinkle = true }
        }
    }

    private func timeChip(_ time: String, symbol: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: symbol).font(.system(size: 12, weight: .semibold))
            Text(time).font(.system(size: 14, weight: .semibold, design: .rounded).monospacedDigit())
        }
        .foregroundStyle(Theme.night)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Theme.nightSoft, in: Capsule())
    }

    private var illustration: some View {
        ZStack {
            Circle()
                .fill(Theme.nightSoft)
                .frame(width: 176, height: 176)
            Circle()
                .fill(Theme.night.opacity(0.12))
                .frame(width: 128, height: 128)
            ForEach(Array(stars.enumerated()), id: \.offset) { index, star in
                Image(systemName: "sparkle")
                    .font(.system(size: star.size, weight: .semibold))
                    .foregroundStyle(Theme.night)
                    .offset(x: star.x, y: star.y)
                    .opacity(twinkle == index.isMultiple(of: 2) ? 1 : 0.25)
                    .scaleEffect(twinkle == index.isMultiple(of: 2) ? 1 : 0.7)
            }
            Image(systemName: "moon.fill")
                .font(.system(size: 64, weight: .semibold))
                .foregroundStyle(Theme.night)
                .rotationEffect(.degrees(twinkle ? -6 : 4))
        }
        .frame(height: 190)
        .accessibilityHidden(true)
    }

    private var stars: [(x: CGFloat, y: CGFloat, size: CGFloat)] {
        [(-62, -50, 14), (58, -62, 10), (70, 30, 16), (-70, 44, 10), (20, 72, 9)]
    }
}

// MARK: - 4. App originali

struct ShieldPage: View {
    let platforms: [Platform]
    let setup: ShieldSetup
    let hasApps: Bool
    let appCount: Int
    var onActivate: () -> Void
    var onChooseApps: () -> Void
    var onNext: () -> Void

    private var active: Bool { setup == .authorized && hasApps }

    var body: some View {
        OnboardingPage {
            illustration
                .padding(.top, Theme.Spacing.s)

            OnboardingHeader(title: "Le app originali",
                             subtitle: "Se apri l'app vera per abitudine, Lume può fermarti con una schermata calma che ti riporta qui.")

            VStack(spacing: Theme.Spacing.l) {
                OnboardingRow(symbol: "hand.raised.fill", title: "Concedi Screen Time",
                              detail: "Il permesso resta sul telefono. Lume non vede quali app usi.")
                OnboardingRow(symbol: "checklist", title: "Scegli le app da bloccare",
                              detail: "Nel selettore di sistema, tocca le app dei tuoi social.")
                OnboardingRow(symbol: "square.and.arrow.up", tint: Theme.night,
                              title: "Per pubblicare c'è la Modalità post",
                              detail: "Riapre le app vere per 10 minuti, poi il blocco torna da solo.")
            }
            .lumeCard()

            status
        } footer: {
            footer
        }
    }

    @ViewBuilder
    private var status: some View {
        if active {
            OnboardingNote(symbol: "checkmark.seal.fill",
                           text: appCount == 1 ? "Blocco attivo su 1 elemento." : "Blocco attivo su \(appCount) elementi.",
                           tint: Theme.success,
                           background: Theme.success.opacity(0.12))
                .transition(.scale(scale: 0.95).combined(with: .opacity))
        } else if setup == .unavailable {
            OnboardingNote(symbol: "leaf.fill",
                           text: "Screen Time non ha risposto. Nessun problema: puoi attivarlo più tardi dalla scheda Blocco.",
                           tint: Theme.accent)
                .transition(.scale(scale: 0.95).combined(with: .opacity))
        } else if setup == .authorized {
            OnboardingNote(symbol: "hand.thumbsup.fill",
                           text: "Permesso concesso. Ora scegli le app da bloccare.",
                           tint: Theme.success,
                           background: Theme.success.opacity(0.12))
                .transition(.scale(scale: 0.95).combined(with: .opacity))
        }
    }

    @ViewBuilder
    private var footer: some View {
        if active {
            Button(action: onNext) { ContinueLabel() }
                .buttonStyle(PrimaryButtonStyle())
            QuietButton("Cambia le app", action: onChooseApps)
        } else if setup == .unavailable {
            Button(action: onNext) { ContinueLabel() }
                .buttonStyle(PrimaryButtonStyle())
            QuietButton("Riprova", action: onActivate)
        } else if setup == .authorized {
            Button("Scegli le app", action: onChooseApps)
                .buttonStyle(PrimaryButtonStyle())
            QuietButton("Più tardi", action: onNext)
        } else {
            Button(action: onActivate) {
                if setup == .requesting {
                    ProgressView().tint(Theme.onAccent)
                } else {
                    Text("Attiva il blocco")
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(setup == .requesting)
            QuietButton("Più tardi", action: onNext)
        }
    }

    private var illustration: some View {
        let shown = Array((platforms.isEmpty ? [.instagram, .youtube] : platforms).prefix(3))
        return ZStack {
            Circle()
                .fill(Theme.accentSoft)
                .frame(width: 176, height: 176)
            HStack(spacing: -14) {
                ForEach(Array(shown.enumerated()), id: \.element) { index, platform in
                    PlatformGlyph(platform: platform, size: 62)
                        .rotationEffect(.degrees((Double(index) - Double(shown.count - 1) / 2) * 9))
                        .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
                        .saturation(active ? 0.2 : 1)
                }
            }
            Image(systemName: active ? "checkmark.shield.fill" : "lock.shield.fill")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(active ? Theme.success : Theme.accent)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 58, height: 58)
                .background(Theme.surface, in: Circle())
                .overlay(Circle().strokeBorder(Theme.border))
                .shadow(color: .black.opacity(0.1), radius: 8, y: 3)
                .offset(x: 52, y: 46)
        }
        .frame(height: 190)
        .animation(Theme.spring, value: active)
        .accessibilityHidden(true)
    }
}

// MARK: - 5. Notifiche

struct NotificationsPage: View {
    /// Il primo social scelto, per l'esempio della schermata di blocco.
    let platform: Platform?
    let status: NotificationSetup
    var onAllow: () -> Void
    var onNext: () -> Void

    @State private var bannerShown = false

    var body: some View {
        OnboardingPage {
            illustration
                .padding(.top, Theme.Spacing.s)

            OnboardingHeader(title: "Una notifica sola",
                             subtitle: "Screen Time non può aprire altre app. Quando tocchi «Vai su Lume» sulla schermata di blocco, arriva una notifica: la tocchi e \(socialName) si accende qui, già filtrato.")

            OnboardingNote(symbol: "bell.slash.fill",
                           text: "Nient'altro: niente promemoria, niente pubblicità, niente messaggi dai social.")

            if status == .granted {
                OnboardingNote(symbol: "checkmark.circle.fill",
                               text: "Notifiche attive.",
                               tint: Theme.success,
                               background: Theme.success.opacity(0.12))
                    .transition(.scale(scale: 0.95).combined(with: .opacity))
            } else if status == .denied {
                OnboardingNote(symbol: "leaf.fill",
                               text: "Va bene così. Puoi attivarle più tardi da Impostazioni di iOS → Lume → Notifiche.",
                               tint: Theme.accent)
                    .transition(.scale(scale: 0.95).combined(with: .opacity))
            }
        } footer: {
            switch status {
            case .idle, .requesting:
                Button(action: onAllow) {
                    if status == .requesting {
                        ProgressView().tint(Theme.onAccent)
                    } else {
                        Text("Consenti le notifiche")
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(status == .requesting)
                QuietButton("Più tardi", action: onNext)
            case .granted, .denied:
                Button(action: onNext) { ContinueLabel() }
                    .buttonStyle(PrimaryButtonStyle())
            }
        }
        .animation(Theme.spring, value: status)
        .task {
            try? await Task.sleep(for: .milliseconds(450))
            withAnimation(Theme.spring) { bannerShown = true }
        }
    }

    private var socialName: String { platform?.title ?? "Instagram" }

    private var illustration: some View {
        ZStack(alignment: .top) {
            // La schermata di blocco, in miniatura.
            // Stessi colori dello scudo vero (Extensions/ShieldConfiguration).
            VStack(spacing: Theme.Spacing.s) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xFFB547))
                Text("\(socialName) ti aspetta in Lume")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(hex: 0xFFF3E0))
                    .multilineTextAlignment(.center)
                Text("Vai su Lume")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(hex: 0x2A1A00))
                    .padding(.horizontal, 22)
                    .padding(.vertical, 9)
                    .background(Color(hex: 0xFFB547), in: Capsule())
                    .padding(.top, 4)
                Text("Incolla un link")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(hex: 0xFFD08A))
            }
            .padding(.horizontal, Theme.Spacing.l)
            .frame(width: 220)
            .padding(.top, 58)
            .padding(.bottom, Theme.Spacing.l)
            .background(
                RadialGradient(colors: [Color(hex: 0x4A3216), Color(hex: 0x2B1D0E)],
                               center: .top, startRadius: 0, endRadius: 220),
                in: RoundedRectangle(cornerRadius: 30, style: .continuous)
            )

            // La notifica che scende.
            HStack(spacing: 10) {
                LumeLogo(size: 26, animated: false)
                    .frame(width: 30, height: 30)
                    .clipped()
                VStack(alignment: .leading, spacing: 1) {
                    Text("Lume")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Text("\(socialName) è pronto in Lume")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer(minLength: 0)
                Text("ora")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding(10)
            .frame(width: 240)
            .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: .black.opacity(0.14), radius: 12, y: 6)
            .offset(y: bannerShown ? -6 : -30)
            .opacity(bannerShown ? 1 : 0)
            .scaleEffect(bannerShown ? 1 : 0.92, anchor: .top)
        }
        .padding(.top, 12)
        .frame(height: 200)
        .accessibilityHidden(true)
    }
}

// MARK: - 6. Pronto

struct ReadyPage: View {
    let name: String
    let selected: [Platform]
    let nightOn: Bool
    let shieldActive: Bool
    let notificationsOn: Bool
    let widgetAdded: Bool
    var onFinish: () -> Void

    @State private var appeared = false

    var body: some View {
        OnboardingPage {
            VStack(spacing: Theme.Spacing.m) {
                LumeLogo(size: 76)
                    .frame(height: 130)
                    .scaleEffect(appeared ? 1 : 0.7)
                    .opacity(appeared ? 1 : 0)
                OnboardingHeader(title: name.isEmpty ? "Tutto pronto" : "Tutto pronto, \(name)",
                                 subtitle: "Ecco com'è impostato Lume. I tuoi social ti aspettano nella Home e nel widget; il resto lo ritocchi quando vuoi dalla scheda Tu.")
            }

            VStack(spacing: 0) {
                summaryRow(symbol: "square.grid.2x2.fill", tint: Theme.accent, title: "Social") {
                    HStack(spacing: -6) {
                        ForEach(selected) { platform in
                            PlatformGlyph(platform: platform, size: 24)
                                .overlay(RoundedRectangle(cornerRadius: 7.2, style: .continuous)
                                    .strokeBorder(Theme.surface, lineWidth: 1.5))
                        }
                    }
                }
                divider
                summaryRow(symbol: "rectangle.grid.2x2.fill", tint: Theme.accent, title: "Widget") {
                    valueText(widgetAdded ? "Sulla schermata Home" : "Più tardi", on: widgetAdded)
                }
                divider
                summaryRow(symbol: "moon.fill", tint: Theme.night, title: "Modalità notte") {
                    valueText(nightOn ? "23 – 7" : "Spenta", on: nightOn)
                }
                divider
                summaryRow(symbol: "lock.shield.fill", tint: Theme.success, title: "App originali") {
                    valueText(shieldActive ? "Bloccate" : "Più tardi", on: shieldActive)
                }
                divider
                summaryRow(symbol: "bell.fill", tint: Theme.accent, title: "Notifiche") {
                    valueText(notificationsOn ? "Attive" : "Più tardi", on: notificationsOn)
                }
            }
            .lumeCard(padding: Theme.Spacing.l)
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 16)
        } footer: {
            Button(action: onFinish) { ContinueLabel(title: "Entra in Lume") }
                .buttonStyle(PrimaryButtonStyle())
        }
        .onAppear {
            withAnimation(Theme.spring.delay(0.1)) { appeared = true }
        }
    }

    private var divider: some View {
        Rectangle().fill(Theme.border).frame(height: 1).padding(.leading, 46)
    }

    private func summaryRow<Value: View>(symbol: String, tint: Color, title: String,
                                         @ViewBuilder value: () -> Value) -> some View {
        HStack(spacing: Theme.Spacing.m) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            Text(title)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Theme.textPrimary)
            Spacer(minLength: Theme.Spacing.s)
            value()
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }

    private func valueText(_ text: String, on: Bool = true) -> some View {
        Text(text)
            .font(.system(size: 15, weight: .semibold, design: .rounded))
            .foregroundStyle(on ? Theme.textPrimary : Theme.textTertiary)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
    }
}
