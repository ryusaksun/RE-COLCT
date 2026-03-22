import SwiftUI
import UIKit

struct FavoriteToggle: ViewModifier {
    let isFavorite: Bool
    let action: () -> Void

    @State private var animationScale: CGFloat = 1.0

    func body(content: Content) -> some View {
        Button {
            withAnimation(.spring(duration: 0.3, bounce: 0.5)) {
                animationScale = 1.3
            }

            // Haptic
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()

            action()

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.spring(duration: 0.2)) {
                    animationScale = 1.0
                }
            }
        } label: {
            content
                .scaleEffect(animationScale)
        }
    }
}

extension View {
    func favoriteToggle(isFavorite: Bool, action: @escaping () -> Void) -> some View {
        modifier(FavoriteToggle(isFavorite: isFavorite, action: action))
    }
}
