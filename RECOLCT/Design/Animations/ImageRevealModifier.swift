import SwiftUI

/// Adds a blur-to-clear reveal effect when an image loads.
struct ImageReveal: ViewModifier {
    let isLoaded: Bool

    func body(content: Content) -> some View {
        content
            .blur(radius: isLoaded ? 0 : 10)
            .opacity(isLoaded ? 1 : 0.3)
            .animation(RETheme.Anim.mediumFade, value: isLoaded)
    }
}

extension View {
    func imageReveal(isLoaded: Bool) -> some View {
        modifier(ImageReveal(isLoaded: isLoaded))
    }
}
