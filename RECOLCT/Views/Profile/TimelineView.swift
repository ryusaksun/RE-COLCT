import SwiftUI
import SwiftData

struct TimelineView: View {
    @Query(sort: \Photo.importedAt, order: .reverse) private var photos: [Photo]
    @Query(sort: \Photobook.importedAt, order: .reverse) private var photobooks: [Photobook]

    @State private var selectedPhotoID: UUID?
    @State private var selectedPhotobookID: UUID?

    @Namespace private var heroNamespace

    private var groupedItems: [(String, [TimelineItem])] {
        var items: [TimelineItem] = []

        for photo in photos {
            items.append(.photo(photo))
        }
        for book in photobooks {
            items.append(.photobook(book))
        }

        items.sort { $0.date > $1.date }

        let grouped = Dictionary(grouping: items) { item in
            item.date.formatted(.dateTime.year().month(.wide))
        }

        // Maintain chronological order (newest first)
        let sortedKeys = grouped.keys.sorted { k1, k2 in
            guard let d1 = grouped[k1]?.first?.date,
                  let d2 = grouped[k2]?.first?.date else { return false }
            return d1 > d2
        }

        return sortedKeys.map { ($0, grouped[$0]!) }
    }

    var body: some View {
        ZStack {
            RETheme.Colors.backgroundPrimary
                .ignoresSafeArea()

            if photos.isEmpty && photobooks.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: RETheme.Spacing.sectionSpacing) {
                        ForEach(groupedItems, id: \.0) { month, items in
                            monthSection(month: month, items: items)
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
                Text("TIMELINE")
                    .reLabelStyle()
            }
        }
        .toolbarBackground(RETheme.Colors.backgroundPrimary, for: .navigationBar)
        .fullScreenCover(item: $selectedPhotoID) { photoID in
            PhotoDetailView(
                photoID: photoID,
                allPhotoIDs: photos.map(\.id),
                namespace: heroNamespace
            )
        }
        .navigationDestination(item: $selectedPhotobookID) { id in
            PhotobookReaderView(photobookID: id)
        }
    }

    // MARK: - Month Section

    private func monthSection(month: String, items: [TimelineItem]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            // Month header
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(month.uppercased())
                    .font(.reTitle)
                    .foregroundStyle(RETheme.Colors.textPrimary)

                Text("\(items.count)")
                    .font(.reMono)
                    .foregroundStyle(RETheme.Colors.textTertiary)
            }

            // Items grid
            LazyVGrid(columns: RETheme.Layout.gridColumns3, spacing: RETheme.Spacing.gridGap) {
                ForEach(items, id: \.id) { item in
                    timelineItemView(item)
                }
            }
        }
    }

    @ViewBuilder
    private func timelineItemView(_ item: TimelineItem) -> some View {
        switch item {
        case .photo(let photo):
            AsyncThumbnailImage(fileName: photo.thumbnailFileName)
                .aspectRatio(1, contentMode: .fill)
                .clipped()
                .matchedGeometryEffect(id: photo.id, in: heroNamespace)
                .onTapGesture { selectedPhotoID = photo.id }

        case .photobook(let book):
            AsyncCoverImage(fileName: book.coverFileName)
                .aspectRatio(1, contentMode: .fill)
                .clipped()
                .overlay(alignment: .bottomTrailing) {
                    Text(book.fileFormat.displayName)
                        .font(.reLabel)
                        .tracking(0.5)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                        .background(Color.black.opacity(0.6))
                        .padding(4)
                }
                .onTapGesture { selectedPhotobookID = book.id }
        }
    }

    // MARK: - Empty

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "clock")
                .font(.system(size: 40, weight: .ultraLight))
                .foregroundStyle(RETheme.Colors.textTertiary)

            Text("NO HISTORY YET")
                .reLabelStyle()

            Text("Your import timeline will appear here")
                .font(.reCaption)
                .foregroundStyle(RETheme.Colors.textSecondary)
        }
    }
}

// MARK: - Timeline Item

private enum TimelineItem {
    case photo(Photo)
    case photobook(Photobook)

    var id: String {
        switch self {
        case .photo(let p): "photo_\(p.id)"
        case .photobook(let b): "book_\(b.id)"
        }
    }

    var date: Date {
        switch self {
        case .photo(let p): p.importedAt
        case .photobook(let b): b.importedAt
        }
    }
}
