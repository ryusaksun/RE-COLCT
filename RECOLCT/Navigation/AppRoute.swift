import Foundation

enum AppRoute: Hashable {
    // Gallery
    case photoDetail(UUID)

    // Library
    case photobookReader(UUID)
    case exhibitionPlayer(UUID)
    case photographerDetail(UUID)
    case createExhibition

    // Profile
    case favorites
    case timeline
    case statistics
    case tagManager
    case settings
}
