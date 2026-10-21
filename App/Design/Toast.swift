import SwiftUI

/// Avviso breve che compare in alto e sparisce da solo ("Reel bloccato · torni alla chat").
struct Toast: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let symbol: String
}

@MainActor
final class ToastCenter: ObservableObject {
    static let shared = ToastCenter()

    @Published private(set) var current: Toast?
    private var hideTask: Task<Void, Never>?

    func show(_ text: String, symbol: String = "leaf.fill", haptic: Bool = true) {
        if haptic { Haptics.blocked() }
        withAnimation(Theme.spring) { current = Toast(text: text, symbol: symbol) }
        hideTask?.cancel()
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.4))
            guard !Task.isCancelled else { return }
            withAnimation(Theme.spring) { self?.current = nil }
        }
    }

    func dismiss() {
        hideTask?.cancel()
        withAnimation(Theme.spring) { current = nil }
    }
}

private struct ToastHost: ViewModifier {
    @ObservedObject var center = ToastCenter.shared

    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if let toast = center.current {
                HStack(spacing: Theme.Spacing.s) {
                    Image(systemName: toast.symbol)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                    Text(toast.text)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(2)
                }
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.vertical, Theme.Spacing.m)
                .background(.regularMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(Theme.border.opacity(0.6)))
                .shadow(color: .black.opacity(0.12), radius: 16, y: 6)
                .padding(.top, Theme.Spacing.s)
                .padding(.horizontal, Theme.Spacing.xl)
                .transition(.move(edge: .top).combined(with: .opacity))
                .onTapGesture { center.dismiss() }
                .id(toast.id)
                .accessibilityAddTraits(.isStaticText)
            }
        }
    }
}

extension View {
    /// Mostra gli avvisi di `ToastCenter.shared` sopra questa vista.
    func toastHost() -> some View { modifier(ToastHost()) }
}
