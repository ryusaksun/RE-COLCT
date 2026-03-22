import SwiftUI

struct CustomTabBar: View {
    @Binding var selectedTab: AppTab

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(RETheme.Colors.separator)
                .frame(height: 0.5)

            HStack {
                ForEach(AppTab.allCases, id: \.rawValue) { tab in
                    Button {
                        withAnimation(RETheme.Anim.quickFade) {
                            selectedTab = tab
                        }
                        let generator = UIImpactFeedbackGenerator(style: .light)
                        generator.impactOccurred()
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 18, weight: selectedTab == tab ? .regular : .ultraLight))
                                .foregroundStyle(
                                    selectedTab == tab
                                        ? RETheme.Colors.textPrimary
                                        : RETheme.Colors.textTertiary
                                )

                            Circle()
                                .fill(RETheme.Colors.accent)
                                .frame(width: 4, height: 4)
                                .opacity(selectedTab == tab ? 1 : 0)
                                .animation(RETheme.Anim.quickFade, value: selectedTab)
                        }
                        .contentTransition(.symbolEffect(.replace))
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.top, 10)
            .padding(.bottom, 6)
        }
        .background(RETheme.Colors.backgroundPrimary)
    }
}
