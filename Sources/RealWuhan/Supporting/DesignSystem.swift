import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

public struct DesignSystem {

    // MARK: - Palette

    public static let ink          = Color(hex: "1D1D1F")
    public static let inkMuted     = Color(hex: "6E6E73")
    public static let inkFaint     = Color(hex: "86868B")
    public static let teal         = Color(hex: "00807A")
    public static let tealMist     = Color(hex: "E8F5F4")
    public static let warmGreen    = Color(hex: "34C759")
    public static let warmRed      = Color(hex: "FF3B30")
    public static let warmAmber    = Color(hex: "FF9500")

    // MARK: - Surfaces (adaptive for dark mode)

    public static let background   = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(hex: "000000")
            : UIColor(hex: "F2F2F7")
    })
    public static let card         = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(hex: "1C1C1E")
            : UIColor.white
    })
    public static let cardElevated = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(hex: "2C2C2E")
            : UIColor(hex: "FCFCFD")
    })
    public static let divider      = Color(UIColor {
        $0.userInterfaceStyle == .dark
            ? UIColor(hex: "38383A")
            : UIColor(hex: "C6C6C8")
    }).opacity(0.6)
    public static let accent       = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(hex: "30B0C8")
            : UIColor(hex: "00807A")
    })
    public static let textPrimary  = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor.white
            : UIColor(hex: "1D1D1F")
    })
    public static let textSecondary = Color(UIColor {
        $0.userInterfaceStyle == .dark
            ? UIColor(hex: "EBEBF5")
            : UIColor(hex: "6E6E73")
    }).opacity(0.85)
    public static let textTertiary = Color(UIColor {
        $0.userInterfaceStyle == .dark
            ? UIColor(hex: "EBEBF5")
            : UIColor(hex: "86868B")
    }).opacity(0.6)
    public static let textOnAccent = Color.white
    public static let accentLight  = Color(UIColor { tc in
        tc.userInterfaceStyle == .dark
            ? UIColor(hex: "1A3A40")
            : UIColor(hex: "E8F5F4")
    })

    // MARK: - Typography (Apple SF Pro scale)

    public enum Typeface {
        public static let largeTitle  = Font.system(size: 34, weight: .bold)
        public static let title       = Font.system(size: 28, weight: .bold)
        public static let title2      = Font.system(size: 22, weight: .bold)
        public static let title3      = Font.system(size: 20, weight: .semibold)
        public static let headline    = Font.system(size: 17, weight: .semibold)
        public static let body        = Font.system(size: 17, weight: .regular)
        public static let callout     = Font.system(size: 16, weight: .regular)
        public static let subheadline = Font.system(size: 15, weight: .regular)
        public static let footnote    = Font.system(size: 13, weight: .regular)
        public static let caption     = Font.system(size: 12, weight: .regular)
        public static let caption2    = Font.system(size: 11, weight: .regular)
        public static let overline    = Font.system(size: 11, weight: .semibold)
    }

    // MARK: - Spacing (8pt grid)

    public enum Space {
        public static let xs  = CGFloat(4)
        public static let sm  = CGFloat(8)
        public static let md  = CGFloat(16)
        public static let lg  = CGFloat(20)
        public static let xl  = CGFloat(24)
        public static let xxl = CGFloat(32)
    }

    // MARK: - Radius

    public enum Radius {
        public static let sm   = CGFloat(8)
        public static let md   = CGFloat(12)
        public static let lg   = CGFloat(16)
        public static let xl   = CGFloat(20)
        public static let pill = CGFloat(999)
    }

    // MARK: - Section primitives

    public static func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(Typeface.caption.weight(.semibold))
            .tracking(0.5)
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
        opacity(disabled ? 0.4 : 1)
    }

    /// Shared card background — eliminates repeated RoundedRectangle+fill+stroke across views.
    public func cardSurface(cornerRadius: CGFloat = DesignSystem.Radius.lg) -> some View {
        background(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(DesignSystem.card)
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(DesignSystem.divider, lineWidth: 0.5)
                )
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
                    .overlay(
                        RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous)
                            .stroke(DesignSystem.divider, lineWidth: 0.5)
                    )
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
                    .padding(.vertical, 10)
                    .background(.regularMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous))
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

#if canImport(UIKit)
extension UIColor {
    convenience init(hex: String) {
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
            red: CGFloat(r) / 255,
            green: CGFloat(g) / 255,
            blue: CGFloat(b) / 255,
            alpha: 1
        )
    }
}
#endif
