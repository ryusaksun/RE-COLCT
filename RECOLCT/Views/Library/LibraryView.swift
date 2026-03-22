import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct LibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Photobook.importedAt, order: .reverse) private var photobooks: [Photobook]
    @Query(sort: \Exhibition.createdAt, order: .reverse) private var exhibitions: [Exhibition]
    @Query(sort: \Photographer.name) private var photographers: [Photographer]

    @State private var showFilePicker = false
    @State private var isImporting = false
    @State private var importError: String?
    @State private var selectedPhotobookID: UUID?
    @State private var selectedExhibitionID: UUID?
    @State private var showCreateExhibition = false
    @State private var showCreatePhotographer = false
    @State private var selectedPhotographerID: UUID?

    var body: some View {
        ZStack {
            RETheme.Colors.backgroundPrimary
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: RETheme.Spacing.sectionSpacing) {
                    // Header
                    Text("LIBRARY")
                        .font(.reHeadline)
                        .foregroundStyle(RETheme.Colors.textPrimary)

                    photobooksPreview
                    exhibitionsPreview
                    photographersPreview
                }
                .padding(.horizontal, RETheme.Spacing.contentPadding)
                .padding(.top, 8)
                .padding(.bottom, RETheme.Layout.tabBarHeight + 80)
            }

        }
        .navigationBarHidden(true)
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [.pdf, .epub],
            allowsMultipleSelection: true
        ) { result in
            if case .success(let urls) = result {
                Task {
                    await importDocuments(urls)
                }
            }
        }
        .overlay {
            if isImporting {
                importingOverlay
            }
        }
        .alert("Import Error", isPresented: .init(
            get: { importError != nil },
            set: { if !$0 { importError = nil } }
        )) {
            Button("OK") { importError = nil }
        } message: {
            Text(importError ?? "")
        }
        .navigationDestination(item: $selectedPhotobookID) { id in
            PhotobookReaderView(photobookID: id)
        }
        .fullScreenCover(item: $selectedExhibitionID) { id in
            ExhibitionPlayerView(exhibitionID: id)
        }
        .sheet(isPresented: $showCreateExhibition) {
            NavigationStack {
                CreateExhibitionView()
            }
        }
        .sheet(isPresented: $showCreatePhotographer) {
            NavigationStack {
                CreatePhotographerView()
            }
        }
        .navigationDestination(item: $selectedPhotographerID) { id in
            PhotographerDetailView(photographerID: id)
        }
        .navigationDestination(for: LibraryRoute.self) { route in
            switch route {
            case .allPhotobooks:
                AllPhotobooksView()
            case .allExhibitions:
                AllExhibitionsView()
            case .allPhotographers:
                AllPhotographersView()
            }
        }
    }

    // MARK: - Preview Sections (shown on main Library page)

    private var photobooksPreview: some View {
        VStack(alignment: .leading, spacing: 12) {
            NavigationLink(value: LibraryRoute.allPhotobooks) {
                sectionHeader(title: "PHOTOBOOKS", count: photobooks.count)
            }

            if photobooks.isEmpty {
                sectionEmpty(icon: "book.closed", message: "Import PDF or ePub photobooks")
            } else {
                // Show first 4 as horizontal scroll
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: RETheme.Spacing.itemSpacing) {
                        ForEach(photobooks.prefix(4), id: \.id) { book in
                            PhotobookCard(photobook: book)
                                .frame(width: 140)
                                .onTapGesture { selectedPhotobookID = book.id }
                        }
                    }
                }
            }
        }
    }

    private var exhibitionsPreview: some View {
        VStack(alignment: .leading, spacing: 12) {
            NavigationLink(value: LibraryRoute.allExhibitions) {
                sectionHeader(title: "EXHIBITIONS", count: exhibitions.count)
            }

            if exhibitions.isEmpty {
                sectionEmpty(icon: "rectangle.stack", message: "Curate your first exhibition")
                    .onTapGesture { showCreateExhibition = true }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: RETheme.Spacing.itemSpacing) {
                        ForEach(exhibitions.prefix(4), id: \.id) { exhibition in
                            ExhibitionCard(exhibition: exhibition)
                                .onTapGesture { selectedExhibitionID = exhibition.id }
                        }
                    }
                }
            }
        }
    }

    private var photographersPreview: some View {
        VStack(alignment: .leading, spacing: 12) {
            NavigationLink(value: LibraryRoute.allPhotographers) {
                sectionHeader(title: "PHOTOGRAPHERS", count: photographers.count)
            }

            if photographers.isEmpty {
                sectionEmpty(icon: "person.2", message: "Add photographers to your collection")
            } else {
                ForEach(photographers.prefix(3), id: \.id) { photographer in
                    PhotographerRow(photographer: photographer)
                        .onTapGesture { selectedPhotographerID = photographer.id }
                }
            }
        }
    }

    private func sectionHeader(title: String, count: Int) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .reLabelStyle()

            Text("\(count)")
                .font(.reLabel)
                .tracking(1)
                .foregroundStyle(RETheme.Colors.textTertiary)

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(RETheme.Colors.textTertiary)
        }
    }

    // MARK: - Full List Sections (shown on detail pages)

    private var photobooksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("PHOTOBOOKS")
                    .reLabelStyle()

                Spacer()

                Text("\(photobooks.count)")
                    .font(.reLabel)
                    .tracking(1)
                    .foregroundStyle(RETheme.Colors.textTertiary)
            }

            if photobooks.isEmpty {
                sectionEmpty(icon: "book.closed", message: "Import PDF or ePub photobooks")
            } else {
                LazyVGrid(columns: RETheme.Layout.gridColumns2, spacing: RETheme.Spacing.itemSpacing) {
                    ForEach(photobooks, id: \.id) { book in
                        PhotobookCard(photobook: book)
                            .onTapGesture {
                                selectedPhotobookID = book.id
                            }
                            .contextMenu {
                                Button {
                                    book.isFavorite.toggle()
                                } label: {
                                    Label(
                                        book.isFavorite ? "Unfavorite" : "Favorite",
                                        systemImage: book.isFavorite ? "heart.slash" : "heart"
                                    )
                                }

                                Button(role: .destructive) {
                                    deletePhotobook(book)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                }
            }
        }
    }

    // MARK: - Exhibitions Section

    private var exhibitionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("EXHIBITIONS")
                    .reLabelStyle()

                Spacer()

                Button {
                    showCreateExhibition = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(RETheme.Colors.accent)
                }
            }

            if exhibitions.isEmpty {
                sectionEmpty(icon: "rectangle.stack", message: "Curate your first exhibition")
                    .onTapGesture { showCreateExhibition = true }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: RETheme.Spacing.itemSpacing) {
                        ForEach(exhibitions, id: \.id) { exhibition in
                            ExhibitionCard(exhibition: exhibition)
                                .onTapGesture {
                                    selectedExhibitionID = exhibition.id
                                }
                                .contextMenu {
                                    Button(role: .destructive) {
                                        modelContext.delete(exhibition)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Photographers Section

    private var photographersSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("PHOTOGRAPHERS")
                    .reLabelStyle()

                Spacer()

                Button {
                    showCreatePhotographer = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(RETheme.Colors.accent)
                }
            }

            if photographers.isEmpty {
                sectionEmpty(icon: "person.2", message: "Add photographers to your collection")
            } else {
                ForEach(photographers, id: \.id) { photographer in
                    PhotographerRow(photographer: photographer)
                        .onTapGesture {
                            selectedPhotographerID = photographer.id
                        }
                        .contextMenu {
                            Button(role: .destructive) {
                                modelContext.delete(photographer)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
            }
        }
    }

    // MARK: - Import Button

    private var importButton: some View {
        Button {
            showFilePicker = true
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(RETheme.Colors.backgroundPrimary)
                .frame(width: 48, height: 48)
                .background(RETheme.Colors.accent)
        }
    }

    // MARK: - Helpers

    private func sectionEmpty(icon: String, message: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .ultraLight))
                .foregroundStyle(RETheme.Colors.textTertiary)

            Text(message)
                .font(.reCaption)
                .foregroundStyle(RETheme.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 24)
    }

    private var importingOverlay: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            VStack(spacing: 12) {
                ProgressView()
                    .tint(RETheme.Colors.textPrimary)
                Text("IMPORTING")
                    .reLabelStyle()
            }
        }
        .allowsHitTesting(false)
    }

    private func importDocuments(_ urls: [URL]) async {
        isImporting = true
        for url in urls {
            do {
                let result = try await DocumentStorageService.shared.processDocument(from: url)
                let photobook = Photobook(
                    title: result.title,
                    fileName: result.fileName,
                    fileFormat: result.fileFormat,
                    pageCount: result.pageCount,
                    fileSize: result.fileSize
                )
                photobook.coverFileName = result.coverFileName
                modelContext.insert(photobook)
                try modelContext.save()
            } catch {
                importError = error.localizedDescription
            }
        }
        isImporting = false
    }

    private func deletePhotobook(_ book: Photobook) {
        Task {
            await DocumentStorageService.shared.deleteDocument(fileName: book.fileName)
            if let cover = book.coverFileName {
                await DocumentStorageService.shared.deleteCover(fileName: cover)
            }
        }
        modelContext.delete(book)
    }
}

// MARK: - Cards

struct PhotobookCard: View {
    let photobook: Photobook

    var body: some View {
        GeometryReader { geo in
            VStack(alignment: .leading, spacing: 6) {
                AsyncCoverImage(fileName: photobook.coverFileName)
                    .frame(width: geo.size.width, height: geo.size.width * 4 / 3)
                    .clipped()
                    .overlay(alignment: .bottomTrailing) {
                        Text(photobook.fileFormat.displayName)
                            .font(.reLabel)
                            .tracking(1)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Color.black.opacity(0.6))
                            .padding(6)
                    }
                    .overlay(alignment: .bottom) {
                        if photobook.lastReadPage > 0, photobook.pageCount > 0 {
                            let progress = Double(photobook.lastReadPage + 1) / Double(photobook.pageCount)
                            Rectangle()
                                .fill(RETheme.Colors.accent)
                                .frame(width: geo.size.width * progress, height: 2)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                Text(photobook.title)
                    .font(.reCaption)
                    .foregroundStyle(RETheme.Colors.textPrimary)
                    .lineLimit(2)

                if let author = photobook.author {
                    Text(author.uppercased())
                        .font(.reLabel)
                        .tracking(1)
                        .foregroundStyle(RETheme.Colors.textSecondary)
                        .lineLimit(1)
                }
            }
            .frame(width: geo.size.width)
        }
        .aspectRatio(3.0 / 5.5, contentMode: .fit)
    }
}

struct ExhibitionCard: View {
    let exhibition: Exhibition

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Rectangle()
                .fill(RETheme.Colors.backgroundSecondary)
                .frame(width: 140, height: 200)
                .overlay {
                    VStack(spacing: 4) {
                        Image(systemName: "rectangle.stack")
                            .font(.system(size: 24, weight: .ultraLight))
                        Text("\(exhibition.photos.count)")
                            .font(.reLabel)
                            .tracking(1)
                    }
                    .foregroundStyle(RETheme.Colors.textTertiary)
                }

            Text(exhibition.title)
                .font(.reCaption)
                .foregroundStyle(RETheme.Colors.textPrimary)
                .lineLimit(1)
                .frame(width: 140, alignment: .leading)
        }
    }
}

struct PhotographerRow: View {
    let photographer: Photographer

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(RETheme.Colors.backgroundSecondary)
                .frame(width: 36, height: 36)
                .overlay {
                    Text(photographer.name.prefix(1).uppercased())
                        .font(.reLabel)
                        .tracking(0)
                        .foregroundStyle(RETheme.Colors.textSecondary)
                }

            VStack(alignment: .leading, spacing: 2) {
                Text(photographer.name)
                    .font(.reBody)
                    .foregroundStyle(RETheme.Colors.textPrimary)

                let count = photographer.photos.count + photographer.photobooks.count
                Text("\(count) works")
                    .font(.reCaption)
                    .foregroundStyle(RETheme.Colors.textSecondary)
            }

            Spacer()
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Library Route

enum LibraryRoute: Hashable {
    case allPhotobooks
    case allExhibitions
    case allPhotographers
}

// MARK: - Full List Views

struct AllPhotobooksView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Photobook.importedAt, order: .reverse) private var photobooks: [Photobook]
    @State private var showFilePicker = false
    @State private var isImporting = false
    @State private var selectedPhotobookID: UUID?

    var body: some View {
        ZStack {
            RETheme.Colors.backgroundPrimary
                .ignoresSafeArea()

            ScrollView {
                LazyVGrid(columns: RETheme.Layout.gridColumns2, spacing: RETheme.Spacing.itemSpacing) {
                    ForEach(photobooks, id: \.id) { book in
                        PhotobookCard(photobook: book)
                            .onTapGesture { selectedPhotobookID = book.id }
                            .contextMenu {
                                Button {
                                    book.isFavorite.toggle()
                                } label: {
                                    Label(book.isFavorite ? "Unfavorite" : "Favorite", systemImage: book.isFavorite ? "heart.slash" : "heart")
                                }
                                Button(role: .destructive) {
                                    deleteBook(book)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                }
                .padding(.horizontal, RETheme.Spacing.contentPadding)
                .padding(.bottom, 80)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("PHOTOBOOKS")
                    .reLabelStyle()
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showFilePicker = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white)
                }
            }
        }
        .tint(.white)
        .fileImporter(isPresented: $showFilePicker, allowedContentTypes: [.pdf, .epub], allowsMultipleSelection: true) { result in
            if case .success(let urls) = result {
                Task {
                    isImporting = true
                    for url in urls {
                        if let r = try? await DocumentStorageService.shared.processDocument(from: url) {
                            let book = Photobook(title: r.title, fileName: r.fileName, fileFormat: r.fileFormat, pageCount: r.pageCount, fileSize: r.fileSize)
                            book.coverFileName = r.coverFileName
                            modelContext.insert(book)
                            try? modelContext.save()
                        }
                    }
                    isImporting = false
                }
            }
        }
        .navigationDestination(item: $selectedPhotobookID) { id in
            PhotobookReaderView(photobookID: id)
        }
    }

    private func deleteBook(_ book: Photobook) {
        Task {
            await DocumentStorageService.shared.deleteDocument(fileName: book.fileName)
            if let c = book.coverFileName { await DocumentStorageService.shared.deleteCover(fileName: c) }
        }
        modelContext.delete(book)
    }
}

struct AllExhibitionsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Exhibition.createdAt, order: .reverse) private var exhibitions: [Exhibition]
    @State private var showCreate = false
    @State private var selectedExhibitionID: UUID?

    var body: some View {
        ZStack {
            RETheme.Colors.backgroundPrimary
                .ignoresSafeArea()

            if exhibitions.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "rectangle.stack")
                        .font(.system(size: 40, weight: .ultraLight))
                        .foregroundStyle(RETheme.Colors.textTertiary)
                    Text("NO EXHIBITIONS YET")
                        .reLabelStyle()
                }
            } else {
                ScrollView {
                    LazyVGrid(columns: RETheme.Layout.gridColumns2, spacing: RETheme.Spacing.itemSpacing) {
                        ForEach(exhibitions, id: \.id) { exhibition in
                            ExhibitionCard(exhibition: exhibition)
                                .onTapGesture { selectedExhibitionID = exhibition.id }
                                .contextMenu {
                                    Button(role: .destructive) { modelContext.delete(exhibition) } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                        }
                    }
                    .padding(.horizontal, RETheme.Spacing.contentPadding)
                    .padding(.bottom, 80)
                }
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("EXHIBITIONS")
                    .reLabelStyle()
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showCreate = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white)
                }
            }
        }
        .tint(.white)
        .sheet(isPresented: $showCreate) {
            NavigationStack { CreateExhibitionView() }
        }
        .fullScreenCover(item: $selectedExhibitionID) { id in
            ExhibitionPlayerView(exhibitionID: id)
        }
    }
}

struct AllPhotographersView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Photographer.name) private var photographers: [Photographer]
    @State private var showCreate = false
    @State private var selectedPhotographerID: UUID?

    var body: some View {
        ZStack {
            RETheme.Colors.backgroundPrimary
                .ignoresSafeArea()

            if photographers.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "person.2")
                        .font(.system(size: 40, weight: .ultraLight))
                        .foregroundStyle(RETheme.Colors.textTertiary)
                    Text("NO PHOTOGRAPHERS YET")
                        .reLabelStyle()
                }
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(photographers, id: \.id) { photographer in
                            PhotographerRow(photographer: photographer)
                                .onTapGesture { selectedPhotographerID = photographer.id }
                                .contextMenu {
                                    Button(role: .destructive) { modelContext.delete(photographer) } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                                .padding(.horizontal, RETheme.Spacing.contentPadding)
                        }
                    }
                    .padding(.bottom, 80)
                }
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("PHOTOGRAPHERS")
                    .reLabelStyle()
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showCreate = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white)
                }
            }
        }
        .tint(.white)
        .sheet(isPresented: $showCreate) {
            NavigationStack { CreatePhotographerView() }
        }
        .navigationDestination(item: $selectedPhotographerID) { id in
            PhotographerDetailView(photographerID: id)
        }
    }
}
