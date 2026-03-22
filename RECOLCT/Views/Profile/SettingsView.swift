import SwiftUI

struct SettingsView: View {
    var body: some View {
        ZStack {
            RETheme.Colors.backgroundPrimary
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Text("RE:COLCT")
                    .font(.reHeadline)
                    .foregroundStyle(RETheme.Colors.textPrimary)

                Text("VERSION 1.0.0")
                    .reLabelStyle()
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("SETTINGS")
                    .reLabelStyle()
            }
        }
        .toolbarBackground(RETheme.Colors.backgroundPrimary, for: .navigationBar)
    }
}
