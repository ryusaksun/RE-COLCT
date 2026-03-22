import Foundation

enum TransitionStyle: String, Codable, CaseIterable {
    case fade
    case slide
    case blur
    case dissolve

    var displayName: String {
        switch self {
        case .fade: "Fade"
        case .slide: "Slide"
        case .blur: "Blur"
        case .dissolve: "Dissolve"
        }
    }
}
