import SwiftUI

/// Impostazioni → Privacy: cosa fa Lume con i tuoi dati (in breve: niente esce dal telefono).
/// Il testo completo è in docs/privacy.md, pubblicato con il codice.
struct PrivacyView: View {
    /// Indirizzo dell'informativa completa, quando sarà pubblicata (GitHub Pages).
    static let policyURL: URL? = URL(string: "https://alessandroloverso.github.io/lume/privacy/")

    private let points: [(symbol: String, title: String, text: String)] = [
        ("person.crop.circle.badge.xmark", "Nessun account Lume",
         "Non devi registrarti. Lume non ha un login suo e non sa chi sei."),
        ("server.rack", "Nessun server",
         "Lume non manda dati a nessuno: niente analisi, niente pubblicità, niente tracciamento."),
        ("iphone", "Tutto resta sul telefono",
         "Preferenze, statistiche, routine e scelte di Screen Time sono salvate solo qui. Le app che scegli in Screen Time sono token anonimi: Lume non vede quali sono."),
        ("globe", "I siti che apri",
         "Quando usi Instagram, YouTube o gli altri dentro Lume, parli direttamente con quei siti, come da Safari. I loro cookie restano sul telefono, separati per account."),
        ("bell", "Notifiche solo locali",
         "L'unica notifica è quella della schermata di blocco, creata sul telefono."),
        ("chevron.left.forwardslash.chevron.right", "Codice aperto",
         "Lume è open source (GPL-3.0): chiunque può controllare che faccia quello che dice."),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                ForEach(points, id: \.title) { point in
                    HStack(alignment: .top, spacing: Theme.Spacing.m) {
                        Image(systemName: point.symbol)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(Theme.accent)
                            .frame(width: 32)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(point.title)
                                .font(.lumeHeadline)
                                .foregroundStyle(Theme.textPrimary)
                            Text(point.text)
                                .font(.lumeBody)
                                .foregroundStyle(Theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .lumeCard()
                }
                if let url = Self.policyURL {
                    Link(destination: url) {
                        Label("Leggi l'informativa completa", systemImage: "doc.text")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .padding(.top, Theme.Spacing.s)
                }
            }
            .padding(Theme.Spacing.l)
        }
        .lumeScreenBackground()
        .navigationTitle("Privacy")
        .navigationBarTitleDisplayMode(.inline)
    }
}
