import SwiftUI
import SwiftData

struct CreateExhibitionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \Photo.importedAt, order: .reverse) private var allPhotos: [Photo]

    @State private var title = ""
    @State private var curatorNote = ""
    @State private var transitionStyle: TransitionStyle = .fade
    @State private var selectedPhotoIDs: Set<UUID> = []
    @State private var autoPlayInterval: Double = 0 // 0 = manual

    var body: some View {
        ZStack {
            RETheme.Colors.backgroundPrimary
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: RETheme.Spacing.sectionSpacing) {
                    metadataSection
                    transitionSection
                    autoPlaySection
                    photoSelectionSection
                }
                .padding(.horizontal, RETheme.Spacing.contentPadding)
                .padding(.bottom, 100)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Cancel") {
                    dismiss()
                }
                .foregroundStyle(RETheme.Colors.textSecondary)
            }

            ToolbarItem(placement: .topBarTrailing) {
                Button("Create") {
                    createExhibition()
                }
                .foregroundStyle(canCreate ? RETheme.Colors.accent : RETheme.Colors.textTertiary)
                .disabled(!canCreate)
            }

            ToolbarItem(placement: .principal) {
                Text("NEW EXHIBITION")
                    .reLabelStyle()
            }
        }
        .toolbarBackground(RETheme.Colors.backgroundPrimary, for: .navigationBar)
    }

    private var canCreate: Bool {
        !title.isEmpty && !selectedPhotoIDs.isEmpty
    }

    // MARK: - Metadata

    private var metadataSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("DETAILS")
                .reLabelStyle()

            TextField("Exhibition title", text: $title)
                .font(.reTitle)
                .foregroundStyle(RETheme.Colors.textPrimary)
                .padding(.vertical, 12)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(RETheme.Colors.separator)
                        .frame(height: 0.5)
                }

            TextField("Curator note (optional)", text: $curatorNote, axis: .vertical)
                .font(.reBody)
                .foregroundStyle(RETheme.Colors.textSecondary)
                .lineLimit(3...6)
                .padding(.vertical, 8)
        }
    }

    // MARK: - Transition Style

    private var transitionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("TRANSITION")
                .reLabelStyle()

            HStack(spacing: 8) {
                ForEach(TransitionStyle.allCases, id: \.rawValue) { style in
                    Button {
                        transitionStyle = style
                    } label: {
                        Text(style.displayName.uppercased())
                            .font(.reLabel)
                            .tracking(1.5)
                            .foregroundStyle(
                                transitionStyle == style
                                    ? RETheme.Colors.textPrimary
                                    : RETheme.Colors.textTertiary
                            )
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                transitionStyle == style
                                    ? RETheme.Colors.accent.opacity(0.2)
                                    : Color.clear
                            )
                            .overlay {
                                Rectangle()
                                    .stroke(
                                        transitionStyle == style
                                            ? RETheme.Colors.accent
                                            : RETheme.Colors.separator,
                                        lineWidth: 0.5
                                    )
                            }
                    }
                }
            }
        }
    }

    // MARK: - Auto Play

    private var autoPlaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("AUTO PLAY")
                .reLabelStyle()

            HStack(spacing: 8) {
                let options: [(String, Double)] = [
                    ("OFF", 0), ("3S", 3), ("5S", 5), ("8S", 8)
                ]
                ForEach(options, id: \.1) { label, interval in
                    Button {
                        autoPlayInterval = interval
                    } label: {
                        Text(label)
                            .font(.reLabel)
                            .tracking(1.5)
                            .foregroundStyle(
                                autoPlayInterval == interval
                                    ? RETheme.Colors.textPrimary
                                    : RETheme.Colors.textTertiary
                            )
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .overlay {
                                Rectangle()
                                    .stroke(
                                        autoPlayInterval == interval
                                            ? RETheme.Colors.accent
                                            : RETheme.Colors.separator,
                                        lineWidth: 0.5
                                    )
                            }
                    }
                }
            }
        }
    }

    // MARK: - Photo Selection

    private var photoSelectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("SELECT PHOTOS")
                    .reLabelStyle()

                Spacer()

                Text("\(selectedPhotoIDs.count) SELECTED")
                    .font(.reLabel)
                    .tracking(1)
                    .foregroundStyle(RETheme.Colors.accent)
            }

            if allPhotos.isEmpty {
                HStack(spacing: 12) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 20, weight: .ultraLight))
                        .foregroundStyle(RETheme.Colors.textTertiary)

                    Text("Import photos first to create an exhibition")
                        .font(.reCaption)
                        .foregroundStyle(RETheme.Colors.textSecondary)
                }
                .padding(.vertical, 24)
            } else {
                LazyVGrid(columns: RETheme.Layout.gridColumns3, spacing: RETheme.Spacing.gridGap) {
                    ForEach(allPhotos, id: \.id) { photo in
                        selectablePhotoItem(photo: photo)
                    }
                }
            }
        }
    }

    private func selectablePhotoItem(photo: Photo) -> some View {
        Color.clear
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                AsyncThumbnailImage(fileName: photo.thumbnailFileName)
            }
            .clipped()
            .overlay {
                if selectedPhotoIDs.contains(photo.id) {
                    ZStack {
                        Color.black.opacity(0.3)

                        Image(systemName: "checkmark")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(RETheme.Colors.accent)
                    }
                }
            }
            .onTapGesture {
                if selectedPhotoIDs.contains(photo.id) {
                    selectedPhotoIDs.remove(photo.id)
                } else {
                    selectedPhotoIDs.insert(photo.id)
                }
            }
    }

    // MARK: - Create

    private func createExhibition() {
        let exhibition = Exhibition(
            title: title,
            transitionStyle: transitionStyle
        )
        exhibition.curatorNote = curatorNote.isEmpty ? nil : curatorNote
        exhibition.autoPlayInterval = autoPlayInterval > 0 ? autoPlayInterval : nil

        // Add selected photos in order
        let selected = allPhotos.filter { selectedPhotoIDs.contains($0.id) }
        exhibition.photos = selected

        if let firstPhoto = selected.first {
            exhibition.coverPhotoId = firstPhoto.id
        }

        modelContext.insert(exhibition)
        dismiss()
    }
}
