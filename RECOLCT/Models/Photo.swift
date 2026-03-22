import Foundation
import SwiftData

@Model
final class Photo {
    @Attribute(.unique) var id: UUID
    var title: String
    var caption: String?
    var fileName: String
    var thumbnailFileName: String?
    var width: Int
    var height: Int
    var fileSize: Int64
    var importedAt: Date
    var isFavorite: Bool
    var sortOrder: Int
    var isOwnWork: Bool

    @Relationship(inverse: \Photographer.photos)
    var photographer: Photographer?

    @Relationship(inverse: \Exhibition.photos)
    var exhibitions: [Exhibition]

    @Relationship(inverse: \Tag.photos)
    var tags: [Tag]

    init(
        title: String,
        fileName: String,
        width: Int,
        height: Int,
        fileSize: Int64,
        isOwnWork: Bool = true
    ) {
        self.id = UUID()
        self.title = title
        self.caption = nil
        self.fileName = fileName
        self.thumbnailFileName = nil
        self.width = width
        self.height = height
        self.fileSize = fileSize
        self.importedAt = Date()
        self.isFavorite = false
        self.sortOrder = 0
        self.isOwnWork = isOwnWork
        self.exhibitions = []
        self.tags = []
    }
}
