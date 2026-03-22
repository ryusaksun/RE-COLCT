import SwiftUI

extension Font {
    // MARK: - Display / Headlines

    /// App title, hero text: 48pt Heavy
    static let reDisplay = Font.system(size: 48, weight: .heavy, design: .default)

    /// Section titles: 34pt Bold
    static let reHeadline = Font.system(size: 34, weight: .bold, design: .default)

    /// Card titles: 20pt Semibold
    static let reTitle = Font.system(size: 20, weight: .semibold, design: .default)

    /// Subtitles: 17pt Medium
    static let reSubtitle = Font.system(size: 17, weight: .medium, design: .default)

    // MARK: - Body

    /// Body text: 15pt Regular
    static let reBody = Font.system(size: 15, weight: .regular, design: .default)

    /// Small body: 13pt Regular
    static let reCaption = Font.system(size: 13, weight: .regular, design: .default)

    // MARK: - Mono / Labels

    /// Tags and metadata: 11pt Mono Light, use with .tracking(2)
    static let reLabel = Font.system(size: 11, weight: .light, design: .monospaced)

    /// Slightly larger mono: 13pt Mono Light
    static let reMono = Font.system(size: 13, weight: .light, design: .monospaced)
}

// MARK: - Text Style Modifier

struct RELabelStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.reLabel)
            .tracking(2)
            .textCase(.uppercase)
            .foregroundStyle(RETheme.Colors.textSecondary)
    }
}

extension View {
    func reLabelStyle() -> some View {
        modifier(RELabelStyle())
    }
}
