import SwiftUI

enum AppTab: Int, CaseIterable {
    case gallery
    case library
    case profile

    var icon: String {
        switch self {
        case .gallery: "square.grid.2x2"
        case .library: "book"
        case .profile: "person"
        }
    }

    var label: String {
        switch self {
        case .gallery: "GALLERY"
        case .library: "LIBRARY"
        case .profile: "PROFILE"
        }
    }
}

struct ContentView: View {
    @State private var selectedTab: AppTab = .gallery

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch selectedTab {
                case .gallery:
                    NavigationStack {
                        GalleryGridView()
                    }
                case .library:
                    NavigationStack {
                        LibraryView()
                    }
                case .profile:
                    NavigationStack {
                        ProfileView()
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            CustomTabBar(selectedTab: $selectedTab)
        }
        .ignoresSafeArea(.container, edges: .bottom)
        .background(RETheme.Colors.backgroundPrimary)
    }
}
