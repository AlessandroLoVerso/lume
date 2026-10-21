import SwiftUI

/// "Incolla un link": incolli un link di un social e si apre qui, filtrato.
struct OpenLinkSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var error: String?
    @FocusState private var focused: Bool

    private var detected: Platform? {
        url(from: text).flatMap(Platform.from(url:))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            HStack(spacing: Theme.Spacing.m) {
                Image(systemName: "link")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 40, height: 40)
                    .background(Theme.accentSoft, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text("Incolla un link")
                        .font(.lumeHeadline)
                        .foregroundStyle(Theme.textPrimary)
                    Text("Un link di Instagram, YouTube, X, Reddit, Facebook o Snapchat: si apre qui, senza il loop.")
                        .font(.lumeCaption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }

            HStack(spacing: Theme.Spacing.s) {
                if let detected {
                    PlatformGlyph(platform: detected, size: 26)
                        .transition(.scale.combined(with: .opacity))
                }
                TextField("https://…", text: $text)
                    .font(.lumeBody)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.go)
                    .focused($focused)
                    .onSubmit(openLink)
                // Incolla senza la richiesta di permesso per gli appunti.
                PasteButton(payloadType: String.self) { strings in
                    guard let first = strings.first else { return }
                    text = first.trimmingCharacters(in: .whitespacesAndNewlines)
                    error = nil
                }
                .labelStyle(.iconOnly)
                .buttonBorderShape(.capsule)
                .tint(Theme.accent)
            }
            .padding(12)
            .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
            .animation(Theme.quick, value: detected)

            if let error {
                Text(error)
                    .font(.lumeCaption)
                    .foregroundStyle(Theme.danger)
            }

            Button(detected.map { "Apri in \($0.title)" } ?? "Apri", action: openLink)
                .buttonStyle(PrimaryButtonStyle())
                .disabled(text.isEmpty)
                .opacity(text.isEmpty ? 0.5 : 1)
        }
        .padding(Theme.Spacing.xl)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.background.ignoresSafeArea())
        .onAppear { focused = true }
    }

    private func url(from text: String) -> URL? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        // I link condivisi a volte arrivano senza schema ("instagram.com/p/…").
        let withScheme = trimmed.contains("://") ? trimmed : "https://" + trimmed
        guard let url = URL(string: withScheme), url.host != nil else { return nil }
        return url
    }

    private func openLink() {
        guard let url = url(from: text), Platform.from(url: url) != nil else {
            Haptics.warning()
            withAnimation(Theme.quick) { error = "Questo link non è di un social che Lume sa aprire." }
            return
        }
        dismiss()
        // Il social si apre a schermo intero quando il foglio ha finito di chiudersi.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(350))
            SocialPresenter.shared.openLink(url)
        }
    }
}
