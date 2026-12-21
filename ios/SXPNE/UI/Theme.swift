import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }

    static let appBg = Color(hex: 0x0A0D14)
    static let card = Color(hex: 0x141A24)
    static let cardSoft = Color(hex: 0x1B2330)
    static let textPrimary = Color.white
    static let textSecondary = Color(hex: 0x9AA6B8)
    static let good = Color(hex: 0x4CD07D)
    static let warn = Color(hex: 0xFFB020)
    static let pink = Color(hex: 0xFF5C7A)
}

enum Pal {
    static func accent(_ platform: GamePlatform) -> Color {
        switch platform {
        case .steam: return Color(hex: 0x66C0F4)
        case .xbox: return Color(hex: 0x4CD964)
        case .epic: return Color(hex: 0xFFFFFF)
        case .playstation: return Color(hex: 0x3D9BFF)
        case .nintendo: return Color(hex: 0xFF4C57)
        }
    }

    static func badgeText(_ platform: GamePlatform) -> Color {
        platform == .epic ? Color(hex: 0x101010) : Color.white
    }

    static func bg(_ platform: GamePlatform) -> Color {
        switch platform {
        case .steam: return Color(hex: 0x0A1520)
        case .xbox: return Color(hex: 0x08160C)
        case .epic: return Color(hex: 0x121318)
        case .playstation: return Color(hex: 0x081426)
        case .nintendo: return Color(hex: 0x1E0B0E)
        }
    }

    static let dealsAccent = Color(hex: 0xB06BFF)
    static let compareAccent = Color(hex: 0x8FD0FF)
    static let budgetAccent = Color(hex: 0xFF9800)
}

struct GlassCard: ViewModifier {
    var fill: Color = .card
    var stroke: Color = Color.white.opacity(0.08)
    var radius: CGFloat = 18

    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(stroke, lineWidth: 1))
    }
}

extension View {
    func glassCard(fill: Color = .card, stroke: Color = Color.white.opacity(0.08), radius: CGFloat = 18) -> some View {
        modifier(GlassCard(fill: fill, stroke: stroke, radius: radius))
    }
}
