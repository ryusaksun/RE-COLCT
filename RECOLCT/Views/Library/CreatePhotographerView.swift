import SwiftUI
import SwiftData

struct CreatePhotographerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    var existingPhotographer: Photographer?

    @State private var name = ""
    @State private var bio = ""
    @State private var website = ""
    @State private var instagram = ""

    var body: some View {
        ZStack {
            RETheme.Colors.backgroundPrimary
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    inputField("Name", text: $name, placeholder: "Photographer name")
                    inputField("Bio", text: $bio, placeholder: "Short biography (optional)", axis: .vertical)
                    inputField("Website", text: $website, placeholder: "https://...")
                    inputField("Instagram", text: $instagram, placeholder: "@handle")
                }
                .padding(.horizontal, RETheme.Spacing.contentPadding)
                .padding(.top, 20)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Cancel") { dismiss() }
                    .foregroundStyle(RETheme.Colors.textSecondary)
            }
            ToolbarItem(placement: .principal) {
                Text(existingPhotographer == nil ? "NEW PHOTOGRAPHER" : "EDIT PHOTOGRAPHER")
                    .reLabelStyle()
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Save") { save() }
                    .foregroundStyle(name.isEmpty ? RETheme.Colors.textTertiary : RETheme.Colors.accent)
                    .disabled(name.isEmpty)
            }
        }
        .toolbarBackground(RETheme.Colors.backgroundPrimary, for: .navigationBar)
        .onAppear {
            if let p = existingPhotographer {
                name = p.name
                bio = p.bio ?? ""
                website = p.website ?? ""
                instagram = p.instagram ?? ""
            }
        }
    }

    private func inputField(_ label: String, text: Binding<String>, placeholder: String, axis: Axis = .horizontal) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label.uppercased())
                .reLabelStyle()

            if axis == .vertical {
                TextField(placeholder, text: text, axis: .vertical)
                    .font(.reBody)
                    .foregroundStyle(RETheme.Colors.textPrimary)
                    .lineLimit(3...6)
                    .padding(.vertical, 8)
            } else {
                TextField(placeholder, text: text)
                    .font(.reBody)
                    .foregroundStyle(RETheme.Colors.textPrimary)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .padding(.vertical, 8)
            }

            Rectangle()
                .fill(RETheme.Colors.separator)
                .frame(height: 0.5)
        }
    }

    private func save() {
        if let p = existingPhotographer {
            p.name = name
            p.bio = bio.isEmpty ? nil : bio
            p.website = website.isEmpty ? nil : website
            p.instagram = instagram.isEmpty ? nil : instagram
        } else {
            let p = Photographer(name: name)
            p.bio = bio.isEmpty ? nil : bio
            p.website = website.isEmpty ? nil : website
            p.instagram = instagram.isEmpty ? nil : instagram
            modelContext.insert(p)
        }
        dismiss()
    }
}
