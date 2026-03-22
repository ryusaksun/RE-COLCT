import SwiftUI

struct AsyncCoverImage: View {
    let fileName: String?

    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                RETheme.Colors.backgroundSecondary
            }
        }
        .task(id: fileName) {
            guard let fileName else { return }

            if let cached = await ImageCache.shared.image(forKey: "cover_" + fileName) {
                self.image = cached
                return
            }

            if let loaded = await DocumentStorageService.shared.loadCover(fileName: fileName) {
                await ImageCache.shared.setImage(loaded, forKey: "cover_" + fileName)
                self.image = loaded
            }
        }
    }
}
