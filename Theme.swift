import SwiftUI

struct Theme {
    // A high-energy, fitness-focused electric cyan
    static let accent = Color(red: 0.0, green: 0.8, blue: 1.0) // electric cyan
    static let darkBackground = Color(red: 0.07, green: 0.24, blue: 0.31)

    // Backgrounds
    static let background = Color(red: 0.55, green: 0.82, blue: 0.90)
    static let cardStroke = Color.primary.opacity(0.12)
}

struct CardStyle: ViewModifier {
    private let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular, in: shape)
                .overlay(shape.strokeBorder(Theme.cardStroke, lineWidth: 1))
        } else {
            content
                .background(.ultraThinMaterial, in: shape)
                .overlay(shape.strokeBorder(Color.white.opacity(0.32), lineWidth: 1))
                .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
        }
    }
}

extension View {
    func cardStyle() -> some View { modifier(CardStyle()) }
}
