import SwiftUI
import SwiftData

struct PhotoEditSheet: View {
    @Bindable var photo: Photo

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \Photographer.name) private var photographers: [Photographer]
    @Query(sort: \Tag.name) private var allTags: [Tag]

    @State private var showCreatePhotographer = false

    var body: some View {
        ZStack {
            RETheme.Colors.backgroundPrimary
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: RETheme.Spacing.sectionSpacing) {
                    titleSection
                    photographerSection
                    tagsSection
                    infoSection
                }
                .padding(.horizontal, RETheme.Spacing.contentPadding)
                .padding(.top, 12)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("EDIT PHOTO")
                    .reLabelStyle()
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Done") { dismiss() }
                    .foregroundStyle(RETheme.Colors.accent)
            }
        }
        .toolbarBackground(RETheme.Colors.backgroundPrimary, for: .navigationBar)
        .sheet(isPresented: $showCreatePhotographer) {
            NavigationStack {
                CreatePhotographerView()
            }
        }
    }

    // MARK: - Title

    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("TITLE")
                .reLabelStyle()

            TextField("Photo title", text: $photo.title)
                .font(.reTitle)
                .foregroundStyle(RETheme.Colors.textPrimary)
                .padding(.vertical, 8)

            Rectangle()
                .fill(RETheme.Colors.separator)
                .frame(height: 0.5)

            TextField("Caption (optional)", text: Binding(
                get: { photo.caption ?? "" },
                set: { photo.caption = $0.isEmpty ? nil : $0 }
            ), axis: .vertical)
                .font(.reBody)
                .foregroundStyle(RETheme.Colors.textSecondary)
                .lineLimit(2...4)
                .padding(.vertical, 4)
        }
    }

    // MARK: - Photographer

    private var photographerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("PHOTOGRAPHER")
                    .reLabelStyle()

                Spacer()

                Button {
                    showCreatePhotographer = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(RETheme.Colors.accent)
                }
            }

            if photographers.isEmpty {
                Text("No photographers yet")
                    .font(.reCaption)
                    .foregroundStyle(RETheme.Colors.textTertiary)
            } else {
                FlowLayout(spacing: 6) {
                    ForEach(photographers, id: \.id) { p in
                        let isSelected = photo.photographer?.id == p.id
                        Button {
                            photo.photographer = isSelected ? nil : p
                        } label: {
                            Text(p.name)
                                .font(.reCaption)
                                .foregroundStyle(
                                    isSelected ? RETheme.Colors.textPrimary : RETheme.Colors.textTertiary
                                )
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .overlay {
                                    Rectangle()
                                        .stroke(
                                            isSelected ? RETheme.Colors.accent : RETheme.Colors.separator,
                                            lineWidth: 0.5
                                        )
                                }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Tags

    private var tagsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("TAGS")
                .reLabelStyle()

            if allTags.isEmpty {
                Text("Create tags in Profile > Tags")
                    .font(.reCaption)
                    .foregroundStyle(RETheme.Colors.textTertiary)
            } else {
                FlowLayout(spacing: 6) {
                    ForEach(allTags, id: \.name) { tag in
                        let isSelected = photo.tags.contains(where: { $0.name == tag.name })
                        Button {
                            if isSelected {
                                photo.tags.removeAll { $0.name == tag.name }
                            } else {
                                photo.tags.append(tag)
                            }
                        } label: {
                            Text(tag.name.uppercased())
                                .font(.reLabel)
                                .tracking(1)
                                .foregroundStyle(
                                    isSelected ? RETheme.Colors.textPrimary : RETheme.Colors.textTertiary
                                )
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .overlay {
                                    Rectangle()
                                        .stroke(
                                            isSelected ? RETheme.Colors.accent : RETheme.Colors.separator,
                                            lineWidth: 0.5
                                        )
                                }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Info

    private var infoSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("INFO")
                .reLabelStyle()

            HStack {
                infoLabel("TYPE", value: photo.isOwnWork ? "Own work" : "Collected")
                Spacer()
                infoLabel("SIZE", value: formatSize(photo.fileSize))
            }

            HStack {
                infoLabel("DIMENSIONS", value: "\(photo.width) × \(photo.height)")
                Spacer()
                infoLabel("IMPORTED", value: photo.importedAt.formatted(.dateTime.month(.abbreviated).day().year()))
            }

            // Own work toggle
            Toggle(isOn: $photo.isOwnWork) {
                Text("Own work")
                    .font(.reBody)
                    .foregroundStyle(RETheme.Colors.textPrimary)
            }
            .tint(RETheme.Colors.accent)
            .padding(.top, 8)
        }
    }

    private func infoLabel(_ label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.reLabel)
                .tracking(1)
                .foregroundStyle(RETheme.Colors.textTertiary)
            Text(value)
                .font(.reCaption)
                .foregroundStyle(RETheme.Colors.textSecondary)
        }
    }

    private func formatSize(_ bytes: Int64) -> String {
        let mb = Double(bytes) / (1024 * 1024)
        return mb >= 1 ? String(format: "%.1f MB", mb) : String(format: "%.0f KB", Double(bytes) / 1024)
    }
}

// MARK: - Simple Flow Layout

struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y), proposal: .unspecified)
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            maxX = max(maxX, x)
        }

        return (CGSize(width: maxX, height: y + rowHeight), positions)
    }
}
