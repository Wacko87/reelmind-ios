import SwiftUI

/// Modern Neo-Brutalist design system for ReelMind (Option 3: off-white canvas, 2px black borders, hard offset shadows, lime & yellow accents).
public enum NeoBrutalTheme {
    public static let canvas = Color(red: 247 / 255, green: 246 / 255, blue: 240 / 255)   // #F7F6F0
    public static let card = Color.white                                                   // #FFFFFF
    public static let ink = Color(red: 10 / 255, green: 10 / 255, blue: 10 / 255)         // #0A0A0A
    public static let muted = Color(red: 82 / 255, green: 82 / 255, blue: 91 / 255)       // #52525B
    public static let lime = Color(red: 132 / 255, green: 204 / 255, blue: 22 / 255)      // #84CC16
    public static let yellow = Color(red: 250 / 255, green: 204 / 255, blue: 21 / 255)    // #FACC15
}

public struct NeoBrutalCardModifier: ViewModifier {
    let background: Color
    let cornerRadius: CGFloat
    let shadowOffset: CGFloat

    public init(
        background: Color = NeoBrutalTheme.card,
        cornerRadius: CGFloat = 14,
        shadowOffset: CGFloat = 4
    ) {
        self.background = background
        self.cornerRadius = cornerRadius
        self.shadowOffset = shadowOffset
    }

    public func body(content: Content) -> some View {
        content
            .background(background, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(NeoBrutalTheme.ink, lineWidth: 2)
            )
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(NeoBrutalTheme.ink)
                    .offset(x: shadowOffset, y: shadowOffset)
            )
    }
}

public struct NeoBrutalPillModifier: ViewModifier {
    let background: Color
    let shadowOffset: CGFloat

    public init(background: Color, shadowOffset: CGFloat = 2) {
        self.background = background
        self.shadowOffset = shadowOffset
    }

    public func body(content: Content) -> some View {
        content
            .background(background, in: Capsule())
            .overlay(Capsule().stroke(NeoBrutalTheme.ink, lineWidth: 1.5))
            .background(
                Capsule()
                    .fill(NeoBrutalTheme.ink)
                    .offset(x: shadowOffset, y: shadowOffset)
            )
    }
}

public extension View {
    func neoBrutalCard(
        background: Color = NeoBrutalTheme.card,
        cornerRadius: CGFloat = 14,
        shadowOffset: CGFloat = 4
    ) -> some View {
        modifier(NeoBrutalCardModifier(background: background, cornerRadius: cornerRadius, shadowOffset: shadowOffset))
    }

    func neoBrutalPill(background: Color, shadowOffset: CGFloat = 2) -> some View {
        modifier(NeoBrutalPillModifier(background: background, shadowOffset: shadowOffset))
    }
}
