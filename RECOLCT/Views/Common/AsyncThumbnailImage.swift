import SwiftUI

struct AsyncThumbnailImage: View {
    let fileName: String?
    var contentMode: ContentMode = .fill

    @State private var image: UIImage?
    @State private var isLoaded = false

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
                    .imageReveal(isLoaded: isLoaded)
            } else {
                RETheme.Colors.backgroundSecondary
            }
        }
        .task(id: fileName) {
            guard let fileName else { return }

            if let cached = await ImageCache.shared.image(forKey: fileName) {
                self.image = cached
                isLoaded = true
                return
            }

            if let loaded = await ImageStorageService.shared.loadThumbnail(fileName: fileName) {
                await ImageCache.shared.setImage(loaded, forKey: fileName)
                self.image = loaded
                // Slight delay for reveal animation
                try? await Task.sleep(for: .milliseconds(50))
                isLoaded = true
            }
        }
    }
}

struct AsyncFullImage: View {
    let fileName: String
    var contentMode: ContentMode = .fit

    @State private var image: UIImage?
    @State private var isLoaded = false

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
                    .imageReveal(isLoaded: isLoaded)
            } else {
                ProgressView()
                    .tint(RETheme.Colors.textSecondary)
            }
        }
        .task(id: fileName) {
            let cacheKey = "full_" + fileName

            if let cached = await ImageCache.shared.image(forKey: cacheKey) {
                self.image = cached
                isLoaded = true
                return
            }

            if let loaded = await ImageStorageService.shared.loadImage(fileName: fileName) {
                await ImageCache.shared.setImage(loaded, forKey: cacheKey)
                self.image = loaded
                try? await Task.sleep(for: .milliseconds(50))
                isLoaded = true
            }
        }
    }
}
