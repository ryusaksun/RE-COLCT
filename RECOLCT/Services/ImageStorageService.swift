import UIKit

actor ImageStorageService {
    static let shared = ImageStorageService()

    private let fileManager = FileManager.default

    private var imagesDirectory: URL {
        let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appending(path: "Images", directoryHint: .isDirectory)
        try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private var thumbnailsDirectory: URL {
        let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appending(path: "Thumbnails", directoryHint: .isDirectory)
        try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    // MARK: - Save

    func saveImage(_ data: Data, fileName: String) throws {
        let url = imagesDirectory.appending(path: fileName)
        try data.write(to: url)
    }

    func saveThumbnail(_ data: Data, fileName: String) throws {
        let url = thumbnailsDirectory.appending(path: fileName)
        try data.write(to: url)
    }

    // MARK: - Load

    func loadImage(fileName: String) -> UIImage? {
        let url = imagesDirectory.appending(path: fileName)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    func loadThumbnail(fileName: String) -> UIImage? {
        let url = thumbnailsDirectory.appending(path: fileName)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    // MARK: - Delete

    func deleteImage(fileName: String) {
        let url = imagesDirectory.appending(path: fileName)
        try? fileManager.removeItem(at: url)
    }

    func deleteThumbnail(fileName: String) {
        let url = thumbnailsDirectory.appending(path: fileName)
        try? fileManager.removeItem(at: url)
    }

    // MARK: - Paths

    func imageURL(fileName: String) -> URL {
        imagesDirectory.appending(path: fileName)
    }

    func thumbnailURL(fileName: String) -> URL {
        thumbnailsDirectory.appending(path: fileName)
    }
}
