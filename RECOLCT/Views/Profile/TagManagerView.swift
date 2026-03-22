import SwiftUI
import SwiftData

struct TagManagerView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Tag.name) private var tags: [Tag]

    @State private var newTagName = ""
    @State private var showAddField = false

    var body: some View {
        ZStack {
            RETheme.Colors.backgroundPrimary
                .ignoresSafeArea()

            if tags.isEmpty && !showAddField {
                emptyState
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if showAddField {
                            addTagField
                        }

                        ForEach(tags, id: \.name) { tag in
                            tagRow(tag)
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
                Text("TAGS")
                    .reLabelStyle()
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddField.toggle()
                } label: {
                    Image(systemName: showAddField ? "xmark" : "plus")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(RETheme.Colors.accent)
                }
            }
        }
        .toolbarBackground(RETheme.Colors.backgroundPrimary, for: .navigationBar)
    }

    // MARK: - Add Tag

    private var addTagField: some View {
        HStack(spacing: 12) {
            TextField("Tag name", text: $newTagName)
                .font(.reBody)
                .foregroundStyle(RETheme.Colors.textPrimary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .onSubmit { addTag() }

            Button("Add") { addTag() }
                .font(.reCaption)
                .foregroundStyle(newTagName.isEmpty ? RETheme.Colors.textTertiary : RETheme.Colors.accent)
                .disabled(newTagName.isEmpty)
        }
        .padding(.vertical, 14)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(RETheme.Colors.separator)
                .frame(height: 0.5)
        }
    }

    private func tagRow(_ tag: Tag) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(RETheme.Colors.accent)
                .frame(width: 6, height: 6)

            Text(tag.name)
                .font(.reBody)
                .foregroundStyle(RETheme.Colors.textPrimary)

            Spacer()

            let count = tag.photos.count + tag.photobooks.count
            Text("\(count)")
                .font(.reMono)
                .foregroundStyle(RETheme.Colors.textTertiary)
        }
        .padding(.vertical, 14)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(RETheme.Colors.separator)
                .frame(height: 0.5)
        }
        .contextMenu {
            Button(role: .destructive) {
                modelContext.delete(tag)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "tag")
                .font(.system(size: 40, weight: .ultraLight))
                .foregroundStyle(RETheme.Colors.textTertiary)

            Text("NO TAGS YET")
                .reLabelStyle()

            Text("Tap + to create a tag")
                .font(.reCaption)
                .foregroundStyle(RETheme.Colors.textSecondary)
        }
    }

    private func addTag() {
        let trimmed = newTagName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard !tags.contains(where: { $0.name == trimmed }) else { return }

        let tag = Tag(name: trimmed)
        modelContext.insert(tag)
        newTagName = ""
    }
}
