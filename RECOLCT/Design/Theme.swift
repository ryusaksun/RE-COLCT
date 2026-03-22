import SwiftUI

enum RETheme {

    // MARK: - Colors

    enum Colors {
        static let backgroundPrimary = Color(hex: 0x000000)
        static let backgroundSecondary = Color(hex: 0x0A0A0A)
        static let backgroundTertiary = Color(hex: 0x141414)

        static let textPrimary = Color(hex: 0xFFFFFF)
        static let textSecondary = Color(hex: 0x808080)
        static let textTertiary = Color(hex: 0x4D4D4D)

        static let accent = Color(hex: 0x1B3FE0) // Klein Blue
        static let separator = Color(hex: 0x333333)
    }

    // MARK: - Spacing

    enum Spacing {
        static let gridGap: CGFloat = 2
        static let contentPadding: CGFloat = 16
        static let sectionSpacing: CGFloat = 32
        static let itemSpacing: CGFloat = 8
        static let tightSpacing: CGFloat = 4
    }

    // MARK: - Corner

    enum Corner {
        static let none: CGFloat = 0
        static let subtle: CGFloat = 2
    }

    // MARK: - Animation

    enum Anim {
        static let heroSpring: Animation = .spring(duration: 0.4, bounce: 0.15)
        static let quickFade: Animation = .easeOut(duration: 0.2)
        static let mediumFade: Animation = .easeInOut(duration: 0.35)
        static let staggerDelay: TimeInterval = 0.05
    }

    // MARK: - Layout

    enum Layout {
        static let tabBarHeight: CGFloat = 56
        static let gridColumns2: [GridItem] = [
            GridItem(.flexible(), spacing: Spacing.gridGap),
            GridItem(.flexible(), spacing: Spacing.gridGap)
        ]
        static let gridColumns3: [GridItem] = [
            GridItem(.flexible(), spacing: Spacing.gridGap),
            GridItem(.flexible(), spacing: Spacing.gridGap),
            GridItem(.flexible(), spacing: Spacing.gridGap)
        ]
    }
}
