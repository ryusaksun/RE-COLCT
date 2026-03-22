import UIKit

actor ThumbnailService {
    static let shared = ThumbnailService()

    private let thumbnailSize: CGFloat = 600

    func generateThumbnail(from imageData: Data) -> Data? {
        guard let image = UIImage(data: imageData) else { return nil }
        let scale = thumbnailSize / max(image.size.width, image.size.height)
        guard scale < 1.0 else { return imageData }

        let newSize = CGSize(
            width: image.size.width * scale,
            height: image.size.height * scale
        )

        let renderer = UIGraphicsImageRenderer(size: newSize)
        let thumbnailImage = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
        return thumbnailImage.jpegData(compressionQuality: 0.8)
    }

    func imageDimensions(from data: Data) -> (width: Int, height: Int)? {
        guard let image = UIImage(data: data) else { return nil }
        return (Int(image.size.width * image.scale), Int(image.size.height * image.scale))
    }
}
