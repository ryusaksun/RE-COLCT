import Foundation
import SwiftData

@Model
final class Photographer {
    @Attribute(.unique) var id: UUID
    var name: String
    var bio: String?
    var website: String?
    var instagram: String?
    var avatarFileName: String?

    var photos: [Photo]
    var photobooks: [Photobook]

    init(name: String) {
        self.id = UUID()
        self.name = name
        self.photos = []
        self.photobooks = []
    }
}
