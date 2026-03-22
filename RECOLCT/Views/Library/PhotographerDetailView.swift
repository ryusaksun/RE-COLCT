import SwiftUI
import SwiftData

struct PhotographerDetailView: View {
    let photographerID: UUID

    @Environment(\.modelContext) private var modelContext
    @State private var showEdit = false
    @State private var selectedPhotoID: UUID?
    @State private var selectedPhotobookID: UUID?

    @Namespace private var heroNamespace

    private var photographer: Photographer? {
        let descriptor = FetchDescriptor<Photographer>(
            predicate: #Predicate { $0.id == photographerID }
        )
        return try? modelContext.fetch(descriptor).first
    }

    var body: some View {
        ZStack {
            RETheme.Colors.backgroundPrimary
                .ignoresSafeArea()

            if let photographer {
                ScrollView {
                    VStack(alignment: .leading, spacing: RETheme.Spacing.sectionSpacing) {
                        headerSection(photographer)
                        photosSection(photographer)
                        photobooksSection(photographer)
                    }
                    .padding(.horizontal, RETheme.Spacing.contentPadding)
                    .padding(.bottom, RETheme.Layout.tabBarHeight + 16)
                }
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showEdit = true
                } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(RETheme.Colors.textSecondary)
                }
            }
        }
        .toolbarBackground(RETheme.Colors.backgroundPrimary, for: .navigationBar)
        .sheet(isPresented: $showEdit) {
            if let photographer {
                NavigationStack {
                    CreatePhotographerView(existingPhotographer: photographer)
                }
            }
        }
        .fullScreenCover(item: $selectedPhotoID) { photoID in
            if let photographer {
                PhotoDetailView(
                    photoID: photoID,
                    allPhotoIDs: photographer.photos.map(\.id),
                    namespace: heroNamespace
                )
            }
        }
        .navigationDestination(item: $selectedPhotobookID) { id in
            PhotobookReaderView(photobookID: id)
        }
    }

    // MARK: - Header

    private func headerSection(_ photographer: Photographer) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(photographer.name)
                .font(.reHeadline)
                .foregroundStyle(RETheme.Colors.textPrimary)

            if let bio = photographer.bio, !bio.isEmpty {
                Text(bio)
                    .font(.reBody)
                    .foregroundStyle(RETheme.Colors.textSecondary)
            }

            HStack(spacing: 16) {
                if let website = photographer.website, !website.isEmpty {
                    Label(website, systemImage: "globe")
                        .font(.reCaption)
                        .foregroundStyle(RETheme.Colors.accent)
                        .lineLimit(1)
                }
                if let ig = photographer.instagram, !ig.isEmpty {
                    Label(ig, systemImage: "camera")
                        .font(.reCaption)
                        .foregroundStyle(RETheme.Colors.accent)
                        .lineLimit(1)
                }
            }

            // Stats
            HStack(spacing: 24) {
                statLabel(value: photographer.photos.count, label: "PHOTOS")
                statLabel(value: photographer.photobooks.count, label: "BOOKS")
            }
            .padding(.top, 4)
        }
    }

    private func statLabel(value: Int, label: String) -> some View {
        VStack(spacing: 2) {
            Text("\(value)")
                .font(.reTitle)
                .foregroundStyle(RETheme.Colors.textPrimary)
            Text(label)
                .reLabelStyle()
        }
    }

    // MARK: - Photos

    private func photosSection(_ photographer: Photographer) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("PHOTOS")
                .reLabelStyle()

            if photographer.photos.isEmpty {
                Text("No photos linked yet")
                    .font(.reCaption)
                    .foregroundStyle(RETheme.Colors.textTertiary)
            } else {
                LazyVGrid(columns: RETheme.Layout.gridColumns3, spacing: RETheme.Spacing.gridGap) {
                    ForEach(photographer.photos, id: \.id) { photo in
                        AsyncThumbnailImage(fileName: photo.thumbnailFileName)
                            .aspectRatio(1, contentMode: .fill)
                            .clipped()
                            .matchedGeometryEffect(id: photo.id, in: heroNamespace)
                            .onTapGesture {
                                selectedPhotoID = photo.id
                            }
                    }
                }
            }
        }
    }

    // MARK: - Photobooks

    private func photobooksSection(_ photographer: Photographer) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("PHOTOBOOKS")
                .reLabelStyle()

            if photographer.photobooks.isEmpty {
                Text("No photobooks linked yet")
                    .font(.reCaption)
                    .foregroundStyle(RETheme.Colors.textTertiary)
            } else {
                LazyVGrid(columns: RETheme.Layout.gridColumns2, spacing: RETheme.Spacing.itemSpacing) {
                    ForEach(photographer.photobooks, id: \.id) { book in
                        PhotobookCard(photobook: book)
                            .onTapGesture {
                                selectedPhotobookID = book.id
                            }
                    }
                }
            }
        }
    }
}
