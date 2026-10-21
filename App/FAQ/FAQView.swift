import SwiftUI

/// Tu → Domande frequenti. Schede che si aprono con un tocco.
struct FAQView: View {
    @State private var expanded: Set<String> = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                intro

                ForEach(FAQContent.sections) { section in
                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        SectionLabel(section.title)
                            .padding(.horizontal, Theme.Spacing.xs)
                        ForEach(section.items) { item in
                            FAQCard(item: item, isExpanded: expanded.contains(item.id)) {
                                toggle(item.id)
                            }
                        }
                    }
                }

                Text("Lume è open source: se una risposta non basta, il README del progetto spiega tutto nel dettaglio.")
                    .font(.lumeCaption)
                    .foregroundStyle(Theme.textTertiary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, Theme.Spacing.s)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, Theme.Spacing.l)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .lumeScreenBackground()
        .navigationTitle("Domande frequenti")
        .navigationBarTitleDisplayMode(.large)
    }

    private var intro: some View {
        HStack(spacing: 14) {
            LumeLogo(size: 34, animated: false)
                .frame(width: 48, height: 48)
            Text("Come funziona Lume, cosa può e non può fare, e perché i tuoi dati restano sul telefono.")
                .font(.system(size: 15))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .lumeCard(padding: Theme.Spacing.l)
    }

    private func toggle(_ id: String) {
        Haptics.selection()
        withAnimation(Theme.spring) {
            if expanded.contains(id) { expanded.remove(id) } else { expanded.insert(id) }
        }
    }
}

private struct FAQCard: View {
    let item: FAQItem
    let isExpanded: Bool
    let onTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onTap) {
                HStack(spacing: Theme.Spacing.m) {
                    Image(systemName: item.symbol)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(width: 34, height: 34)
                        .background(Theme.accentSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .accessibilityHidden(true)
                    Text(item.question)
                        .font(.lumeHeadline)
                        .foregroundStyle(Theme.textPrimary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: Theme.Spacing.s)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Theme.textTertiary)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .padding(Theme.Spacing.l)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
            .accessibilityAddTraits(.isHeader)
            .accessibilityHint(isExpanded ? "Tocca per chiudere" : "Tocca per leggere la risposta")

            if isExpanded {
                Text(Self.render(item.answer))
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.textSecondary)
                    .tint(Theme.accent)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Theme.Spacing.l)
                    .padding(.leading, 34 + Theme.Spacing.m)
                    .padding(.bottom, Theme.Spacing.l)
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .offset(y: -8)),
                        removal: .opacity
                    ))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.tile + 4, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.tile + 4, style: .continuous)
                .strokeBorder(isExpanded ? Theme.accent.opacity(0.5) : Theme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.tile + 4, style: .continuous))
        .shadow(color: .black.opacity(isExpanded ? 0.06 : 0.03), radius: isExpanded ? 12 : 6, y: 3)
    }

    /// Markdown semplice (grassetto, corsivo, `codice`) mantenendo gli a capo.
    static func render(_ markdown: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: markdown, options: options)) ?? AttributedString(markdown)
    }
}
