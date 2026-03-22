import SwiftUI
import SwiftData

struct FavoritesView: View {
    @Query(filter: #Predicate<Photo> { $0.isFavorite },
           sort: \Photo.importedAt, order: .reverse) private var favoritePhotos: [Photo]

    @Query(filter: #Predicate<Photobook> { $0.isFavorite },
           sort: \Photobook.importedAt, order: .reverse) private var favoriteBooks: [Photobook]

    @State private var selectedPhotoID: UUID?
    @State private var selectedPhotobookID: UUID?

    @Namespace private var heroNamespace

    var body: some View {
        ZStack {
            RETheme.Colors.backgroundPrimary
                .ignoresSafeArea()

            if favoritePhotos.isEmpty && favoriteBooks.isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: RETheme.Spacing.sectionSpacing) {
                        if !favoritePhotos.isEmpty {
                            photosSection
                        }
                        if !favoriteBooks.isEmpty {
                            booksSection
                        }
                    }
                    .padding(.horizontal, RETheme.Spacing.contentPadding)
                    .padding(.bottom, RETheme.Layout.tabBarHeight + 16)
                }
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("FAVORITES")
                    .reLabelStyle()
            }
        }
        .toolbarBackground(RETheme.Colors.backgroundPrimary, for: .navigationBar)
        .fullScreenCover(item: $selectedPhotoID) { photoID in
            PhotoDetailView(
                photoID: photoID,
                allPhotoIDs: favoritePhotos.map(\.id),
                namespace: heroNamespace
            )
        }
        .navigationDestination(item: $selectedPhotobookID) { id in
            PhotobookReaderView(photobookID: id)
        }
    }

    // MARK: - Photos

    private var photosSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("PHOTOS")
                .reLabelStyle()

            LazyVGrid(columns: RETheme.Layout.gridColumns3, spacing: RETheme.Spacing.gridGap) {
                ForEach(favoritePhotos, id: \.id) { photo in
                    AsyncThumbnailImage(fileName: photo.thumbnailFileName)
                        .aspectRatio(1, contentMode: .fill)
                        .clipped()
                        .matchedGeometryEffect(id: photo.id, in: heroNamespace)
                        .onTapGesture { selectedPhotoID = photo.id }
                }
            }
        }
    }

    // MARK: - Books

    private var booksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("PHOTOBOOKS")
                .reLabelStyle()

            LazyVGrid(columns: RETheme.Layout.gridColumns2, spacing: RETheme.Spacing.itemSpacing) {
                ForEach(favoriteBooks, id: \.id) { book in
                    PhotobookCard(photobook: book)
                        .onTapGesture { selectedPhotobookID = book.id }
                }
            }
        }
    }

    // MARK: - Empty

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "heart")
                .font(.system(size: 40, weight: .ultraLight))
                .foregroundStyle(RETheme.Colors.textTertiary)

            Text("NO FAVORITES YET")
                .reLabelStyle()

            Text("Mark photos and books as favorites")
                .font(.reCaption)
                .foregroundStyle(RETheme.Colors.textSecondary)
        }
    }
}
