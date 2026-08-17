import Foundation
import SwiftUI

public struct DesignSystem {

    // MARK: - Palette (Nothing OS inspired: monochrome + single accent)

    public static let ink          = Color(hex: "1D1D1F")
    public static let inkMuted     = Color(hex: "6E6E73")
    public static let inkFaint     = Color(hex: "86868B")
    public static let accent       = Color(hex: "FFFFFF")  // Nothing white accent
    public static let accentTint   = Color(hex: "8A8A8E")  // subtle gray accent
    public static let warmGreen    = Color(hex: "34C759")
    public static let warmRed      = Color(hex: "FF3B30")
    public static let warmAmber    = Color(hex: "FF9500")

    // MARK: - Surfaces (transparent / glassy layers)

    public static let background   = Color.black.opacity(0.92)
    public static let card         = Color.white.opacity(0.08)
    public static let cardElevated = Color.white.opacity(0.14)
    public static let divider      = Color.white.opacity(0.12)
    public static let textPrimary  = Color.white
    public static let textSecondary = Color.white.opacity(0.78)
    public static let textTertiary = Color.white.opacity(0.56)
    public static let textOnAccent = Color.black
    public static let accentLight  = Color.white.opacity(0.16)

    // MARK: - Typography (Nothing style: tight tracking, clear hierarchy)

    public enum Typeface {
        public static let largeTitle  = Font.system(size: 34, weight: .bold, design: .default)
        public static let title       = Font.system(size: 28, weight: .bold, design: .default)
        public static let title2      = Font.system(size: 22, weight: .bold, design: .default)
        public static let title3      = Font.system(size: 20, weight: .semibold, design: .default)
        public static let headline    = Font.system(size: 17, weight: .semibold, design: .default)
        public static let body        = Font.system(size: 17, weight: .regular, design: .default)
        public static let callout     = Font.system(size: 16, weight: .regular, design: .default)
        public static let subheadline = Font.system(size: 15, weight: .regular, design: .default)
        public static let footnote    = Font.system(size: 13, weight: .regular, design: .default)
        public static let caption     = Font.system(size: 12, weight: .medium, design: .default)
        public static let caption2    = Font.system(size: 11, weight: .medium, design: .default)
        public static let overline    = Font.system(size: 11, weight: .semibold, design: .default)
        public static let mono        = Font.system(size: 13, weight: .regular, design: .monospaced)
    }

    // MARK: - Spacing (Nothing style: airy, more breathing room)

    public enum Space {
        public static let xs  = CGFloat(6)
        public static let sm  = CGFloat(10)
        public static let md  = CGFloat(18)
        public static let lg  = CGFloat(24)
        public static let xl  = CGFloat(32)
        public static let xxl = CGFloat(44)
    }

    // MARK: - Radius (larger, softer corners)

    public enum Radius {
        public static let sm   = CGFloat(12)
        public static let md   = CGFloat(18)
        public static let lg   = CGFloat(24)
        public static let xl   = CGFloat(28)
        public static let pill = CGFloat(999)
    }

    // MARK: - Section primitives

    public static func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(Typeface.caption.weight(.semibold))
            .tracking(1.2)
            .foregroundStyle(textSecondary)
            .padding(.top, Space.md)
            .padding(.bottom, Space.xs)
    }
}

// MARK: - View Modifiers

extension View {
    public func dsOfflineBanner(isOnline: Bool, message: String) -> some View {
        modifier(FloatingOfflineBanner(isOnline: isOnline, message: message))
    }

    public func modernListBackground() -> some View {
        modifier(ModernListBackground())
    }

    public func cardListCell() -> some View {
        modifier(CardListCell())
    }

    public func dsDisabledOpacity(_ disabled: Bool) -> some View {
        opacity(disabled ? 0.35 : 1)
    }

    /// Nothing-style card: translucent, no border, soft shadow.
    public func nothingCard(cornerRadius: CGFloat = DesignSystem.Radius.lg) -> some View {
        background(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(DesignSystem.card)
                .shadow(color: .black.opacity(0.18), radius: 16, x: 0, y: 8)
        )
    }
}

// MARK: - Modifiers

struct ModernListBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(DesignSystem.background)
    }
}

struct CardListCell: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(DesignSystem.Space.md)
            .background(
                RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous)
                    .fill(DesignSystem.card)
                    .shadow(color: .black.opacity(0.12), radius: 12, x: 0, y: 6)
            )
    }
}

struct FloatingOfflineBanner: ViewModifier {
    let isOnline: Bool
    let message: String

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if !isOnline {
                    HStack(spacing: DesignSystem.Space.sm) {
                        Image(systemName: "wifi.slash")
                            .font(.caption)
                            .foregroundStyle(DesignSystem.warmRed)
                        Text(message)
                            .font(DesignSystem.Typeface.caption.weight(.medium))
                            .foregroundStyle(DesignSystem.textPrimary)
                        Spacer()
                    }
                    .padding(.horizontal, DesignSystem.Space.md)
                    .padding(.vertical, 12)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous))
                    .padding(.horizontal, DesignSystem.Space.md)
                    .padding(.top, DesignSystem.Space.xs)
                }
            }
    }
}

// MARK: - Color Hex Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r, g, b: UInt64
        switch hex.count {
        case 3: (r, g, b) = ((int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: (r, g, b) = (int >> 16, int >> 8 & 0xFF, int & 0xFF)
        default: (r, g, b) = (0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: 1
        )
    }
}
