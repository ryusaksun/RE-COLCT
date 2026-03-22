import UIKit
import PhotosUI
import SwiftUI
import SwiftData

@Observable
final class ImportService {
    var isImporting = false
    var importError: String?

    @MainActor
    func importPhotos(
        from results: [PhotosPickerItem],
        context: ModelContext
    ) async {
        isImporting = true
        importError = nil

        for item in results {
            do {
                guard let data = try await item.loadTransferable(type: Data.self) else {
                    continue
                }
                try await processAndSave(imageData: data, context: context)
            } catch {
                importError = error.localizedDescription
            }
        }

        isImporting = false
    }

    @MainActor
    func importFromFileURLs(
        _ urls: [URL],
        context: ModelContext
    ) async {
        isImporting = true
        importError = nil

        for url in urls {
            guard url.startAccessingSecurityScopedResource() else { continue }
            defer { url.stopAccessingSecurityScopedResource() }

            do {
                let data = try Data(contentsOf: url)
                let title = url.deletingPathExtension().lastPathComponent
                try await processAndSave(imageData: data, title: title, context: context)
            } catch {
                importError = error.localizedDescription
            }
        }

        isImporting = false
    }

    @MainActor
    private func processAndSave(
        imageData: Data,
        title: String? = nil,
        context: ModelContext
    ) async throws {
        let fileName = UUID().uuidString + ".jpg"
        let thumbFileName = "thumb_" + fileName

        // Get dimensions
        let dimensions = await ThumbnailService.shared.imageDimensions(from: imageData)
        let width = dimensions?.width ?? 0
        let height = dimensions?.height ?? 0

        // Save original
        try await ImageStorageService.shared.saveImage(imageData, fileName: fileName)

        // Generate and save thumbnail
        if let thumbData = await ThumbnailService.shared.generateThumbnail(from: imageData) {
            try await ImageStorageService.shared.saveThumbnail(thumbData, fileName: thumbFileName)
        }

        // Create model
        let photo = Photo(
            title: title ?? "Untitled",
            fileName: fileName,
            width: width,
            height: height,
            fileSize: Int64(imageData.count)
        )
        photo.thumbnailFileName = thumbFileName

        context.insert(photo)
        try context.save()
    }
}
