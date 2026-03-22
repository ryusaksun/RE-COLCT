import SwiftUI
import SwiftData

struct ProfileView: View {
    @Query private var photos: [Photo]
    @Query private var photobooks: [Photobook]
    @Query private var exhibitions: [Exhibition]

    var body: some View {
        ZStack {
            RETheme.Colors.backgroundPrimary
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: RETheme.Spacing.sectionSpacing) {
                    // Header
                    Text("PROFILE")
                        .font(.reHeadline)
                        .foregroundStyle(RETheme.Colors.textPrimary)

                    statsSection
                    menuSection
                }
                .padding(.horizontal, RETheme.Spacing.contentPadding)
                .padding(.top, 8)
                .padding(.bottom, RETheme.Layout.tabBarHeight + 16)
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(for: ProfileRoute.self) { route in
            switch route {
            case .favorites:
                FavoritesView()
            case .timeline:
                TimelineView()
            case .statistics:
                StatisticsView()
            case .tags:
                TagManagerView()
            case .settings:
                SettingsView()
            }
        }
    }

    // MARK: - Stats

    private var statsSection: some View {
        HStack(spacing: 0) {
            statBlock(value: photos.count, label: "PHOTOS")
            statBlock(value: photobooks.count, label: "BOOKS")
            statBlock(value: exhibitions.count, label: "SHOWS")
        }
    }

    private func statBlock(value: Int, label: String) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.reDisplay)
                .foregroundStyle(RETheme.Colors.textPrimary)

            Text(label)
                .reLabelStyle()
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Menu

    private var menuSection: some View {
        VStack(spacing: 0) {
            NavigationLink(value: ProfileRoute.favorites) {
                menuRowContent(icon: "heart", title: "Favorites")
            }
            NavigationLink(value: ProfileRoute.timeline) {
                menuRowContent(icon: "clock", title: "Timeline")
            }
            NavigationLink(value: ProfileRoute.statistics) {
                menuRowContent(icon: "chart.bar", title: "Statistics")
            }
            NavigationLink(value: ProfileRoute.tags) {
                menuRowContent(icon: "tag", title: "Tags")
            }
            NavigationLink(value: ProfileRoute.settings) {
                menuRowContent(icon: "gear", title: "Settings")
            }
        }
    }

    private func menuRowContent(icon: String, title: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .light))
                .foregroundStyle(RETheme.Colors.accent)
                .frame(width: 24)

            Text(title)
                .font(.reBody)
                .foregroundStyle(RETheme.Colors.textPrimary)

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .light))
                .foregroundStyle(RETheme.Colors.textTertiary)
        }
        .padding(.vertical, 14)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(RETheme.Colors.separator)
                .frame(height: 0.5)
        }
    }
}

enum ProfileRoute: Hashable {
    case favorites
    case timeline
    case statistics
    case tags
    case settings
}
