import Foundation
import SwiftData

@Model
final class Exhibition {
    @Attribute(.unique) var id: UUID
    var title: String
    var curatorNote: String?
    var coverPhotoId: UUID?
    var createdAt: Date
    var isFeatured: Bool
    var transitionStyle: TransitionStyle
    var autoPlayInterval: TimeInterval?

    var photos: [Photo]

    init(
        title: String,
        transitionStyle: TransitionStyle = .fade
    ) {
        self.id = UUID()
        self.title = title
        self.createdAt = Date()
        self.isFeatured = false
        self.transitionStyle = transitionStyle
        self.photos = []
    }
}
