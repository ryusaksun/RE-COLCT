import Foundation
import SwiftData

@Model
final class Photobook {
    @Attribute(.unique) var id: UUID
    var title: String
    var author: String?
    var bookDescription: String?
    var fileName: String
    var fileFormat: FileFormat
    var coverFileName: String?
    var pageCount: Int
    var fileSize: Int64
    var importedAt: Date
    var isFavorite: Bool
    var lastReadPage: Int

    @Relationship(inverse: \Photographer.photobooks)
    var photographer: Photographer?

    @Relationship(inverse: \Tag.photobooks)
    var tags: [Tag]

    init(
        title: String,
        fileName: String,
        fileFormat: FileFormat,
        pageCount: Int,
        fileSize: Int64
    ) {
        self.id = UUID()
        self.title = title
        self.fileName = fileName
        self.fileFormat = fileFormat
        self.pageCount = pageCount
        self.fileSize = fileSize
        self.importedAt = Date()
        self.isFavorite = false
        self.lastReadPage = 0
        self.tags = []
    }
}
