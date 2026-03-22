import SwiftUI
import SwiftData
import PhotosUI

struct GalleryGridView: View {
    @Binding var hideChrome: Bool

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Photo.importedAt, order: .reverse) private var allPhotos: [Photo]
    @Query(sort: \Tag.name) private var allTags: [Tag]

    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var showFilePicker = false
    @State private var showImportMenu = false
    @State private var importService = ImportService()
    @State private var selectedPhotoID: UUID?
    @State private var activeFilter: GalleryFilter = .all
    @State private var lastScrollOffset: CGFloat = 0

    @Namespace private var heroNamespace

    private var photos: [Photo] {
        switch activeFilter {
        case .all:
            allPhotos
        case .favorites:
            allPhotos.filter(\.isFavorite)
        case .tag(let tagName):
            allPhotos.filter { $0.tags.contains(where: { $0.name == tagName }) }
        }
    }

    var body: some View {
        ZStack {
            RETheme.Colors.backgroundPrimary
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                if !hideChrome {
                    HStack(spacing: 0) {
                        Text("RE")
                            .font(.system(size: 28, weight: .heavy))
                            .foregroundStyle(RETheme.Colors.textPrimary)
                        Text(":")
                            .font(.system(size: 28, weight: .heavy))
                            .foregroundStyle(RETheme.Colors.accent)
                            .baselineOffset(3)
                        Text("COLCT")
                            .font(.system(size: 28, weight: .heavy))
                            .foregroundStyle(RETheme.Colors.textPrimary)
                        Spacer()
                    }
                    .padding(.horizontal, RETheme.Spacing.contentPadding)
                    .padding(.top, 12)
                    .padding(.bottom, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                if allPhotos.isEmpty {
                    Spacer()
                    emptyState
                    Spacer()
                } else {
                    if !hideChrome {
                        filterBar
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    if photos.isEmpty {
                        Spacer()
                        Text("No matching photos")
                            .font(.reCaption)
                            .foregroundStyle(RETheme.Colors.textTertiary)
                        Spacer()
                    } else {
                        photoGrid
                    }
                }
            }

            // Import button
            if !hideChrome {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        importButton
                            .padding(.trailing, RETheme.Spacing.contentPadding)
                            .padding(.bottom, RETheme.Layout.tabBarHeight + 16)
                    }
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .navigationBarHidden(true)
        .overlay {
            if importService.isImporting {
                importingOverlay
            }
        }
        .photosPicker(
            isPresented: $showImportMenu,
            selection: $selectedItems,
            maxSelectionCount: 50,
            matching: .images
        )
        .onChange(of: selectedItems) { _, newItems in
            guard !newItems.isEmpty else { return }
            Task {
                await importService.importPhotos(from: newItems, context: modelContext)
                selectedItems = []
            }
        }
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [.image],
            allowsMultipleSelection: true
        ) { result in
            if case .success(let urls) = result {
                Task {
                    await importService.importFromFileURLs(urls, context: modelContext)
                }
            }
        }
        .navigationDestination(item: $selectedPhotoID) { photoID in
            PhotoDetailView(
                photoID: photoID,
                allPhotoIDs: photos.map(\.id),
                namespace: heroNamespace
            )
            .navigationTransition(.zoom(sourceID: photoID, in: heroNamespace))
        }
    }

    // MARK: - Filter Bar

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                filterChip("ALL", isActive: activeFilter == .all) {
                    activeFilter = .all
                }

                filterChip("FAVORITES", isActive: activeFilter == .favorites) {
                    activeFilter = .favorites
                }

                ForEach(allTags, id: \.name) { tag in
                    filterChip(tag.name.uppercased(), isActive: activeFilter == .tag(tag.name)) {
                        activeFilter = .tag(tag.name)
                    }
                }
            }
            .padding(.horizontal, RETheme.Spacing.contentPadding)
            .padding(.vertical, 10)
        }
    }

    private func filterChip(_ label: String, isActive: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.reLabel)
                .tracking(1.5)
                .foregroundStyle(isActive ? RETheme.Colors.textPrimary : RETheme.Colors.textTertiary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(isActive ? RETheme.Colors.accent.opacity(0.15) : .clear)
                .overlay {
                    Rectangle()
                        .stroke(isActive ? RETheme.Colors.accent : RETheme.Colors.separator, lineWidth: 0.5)
                }
        }
    }

    // MARK: - Photo Grid

    private var photoGrid: some View {
        ScrollView {
            Color.clear.frame(height: 0)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.frame(in: .named("gallery")).minY
                } action: { newOffset in
                    let delta = newOffset - lastScrollOffset
                    lastScrollOffset = newOffset

                    // Near top — always show chrome
                    if newOffset > -10 && hideChrome {
                        withAnimation(RETheme.Anim.mediumFade) {
                            hideChrome = false
                        }
                        return
                    }

                    // Scrolling up — hide
                    if delta < -8 && !hideChrome {
                        withAnimation(RETheme.Anim.mediumFade) {
                            hideChrome = true
                        }
                    }
                    // Scrolling down — show
                    if delta > 8 && hideChrome {
                        withAnimation(RETheme.Anim.mediumFade) {
                            hideChrome = false
                        }
                    }
                }

            WaterfallLayout(columns: 2, spacing: RETheme.Spacing.gridGap) {
                ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                    PhotoGridItem(photo: photo, namespace: heroNamespace)
                        .matchedTransitionSource(id: photo.id, in: heroNamespace) { config in
                            config.clipShape(RoundedRectangle(cornerRadius: 0))
                                .background(.black)
                        }
                        .staggeredAppear(index: index % 12)
                        .onTapGesture {
                            selectedPhotoID = photo.id
                        }
                        .contextMenu {
                            Button {
                                photo.isFavorite.toggle()
                            } label: {
                                Label(
                                    photo.isFavorite ? "Unfavorite" : "Favorite",
                                    systemImage: photo.isFavorite ? "heart.slash" : "heart"
                                )
                            }

                            Button(role: .destructive) {
                                deletePhoto(photo)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
            }
            .padding(.horizontal, RETheme.Spacing.gridGap)
            .padding(.bottom, hideChrome ? 20 : RETheme.Layout.tabBarHeight + 80)
        }
        .coordinateSpace(name: "gallery")
    }

    // MARK: - Import Button

    private var importButton: some View {
        Menu {
            Button {
                showImportMenu = true
            } label: {
                Label("Photo Library", systemImage: "photo.on.rectangle")
            }

            Button {
                showFilePicker = true
            } label: {
                Label("Files", systemImage: "folder")
            }
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(RETheme.Colors.backgroundPrimary)
                .frame(width: 48, height: 48)
                .background(RETheme.Colors.accent)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 48, weight: .ultraLight))
                .foregroundStyle(RETheme.Colors.textTertiary)

            Text("NO PHOTOS YET")
                .reLabelStyle()

            Text("Tap + to import photos")
                .font(.reCaption)
                .foregroundStyle(RETheme.Colors.textSecondary)
        }
    }

    // MARK: - Importing Overlay

    private var importingOverlay: some View {
        ZStack {
            Color.black.opacity(0.6)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                ProgressView()
                    .tint(RETheme.Colors.textPrimary)

                Text("IMPORTING")
                    .reLabelStyle()
            }
        }
        .allowsHitTesting(false)
    }

    // MARK: - Actions

    private func deletePhoto(_ photo: Photo) {
        Task {
            await ImageStorageService.shared.deleteImage(fileName: photo.fileName)
            if let thumb = photo.thumbnailFileName {
                await ImageStorageService.shared.deleteThumbnail(fileName: thumb)
            }
        }
        modelContext.delete(photo)
    }
}

// MARK: - Grid Item

struct PhotoGridItem: View {
    let photo: Photo
    var namespace: Namespace.ID

    private var aspectRatio: CGFloat {
        guard photo.width > 0, photo.height > 0 else { return 1 }
        return CGFloat(photo.width) / CGFloat(photo.height)
    }

    var body: some View {
        Color.clear
            .aspectRatio(aspectRatio, contentMode: .fit)
            .overlay {
                AsyncThumbnailImage(fileName: photo.thumbnailFileName)
            }
            .clipped()
            .overlay(alignment: .topTrailing) {
                if photo.isFavorite {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(RETheme.Colors.accent)
                        .padding(6)
                }
            }
    }
}

// MARK: - Gallery Filter

enum GalleryFilter: Equatable {
    case all
    case favorites
    case tag(String)
}

// MARK: - UUID Identifiable

extension UUID: @retroactive Identifiable {
    public var id: UUID { self }
}
