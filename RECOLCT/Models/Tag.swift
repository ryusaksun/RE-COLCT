import Foundation
import SwiftData

@Model
final class Tag {
    @Attribute(.unique) var name: String
    var colorHex: String?

    var photos: [Photo]
    var photobooks: [Photobook]

    init(name: String, colorHex: String? = nil) {
        self.name = name
        self.colorHex = colorHex
        self.photos = []
        self.photobooks = []
    }
}
