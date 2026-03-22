import SwiftUI
import SwiftData

struct ExhibitionPlayerView: View {
    let exhibitionID: UUID

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var currentIndex = 0
    @State private var showUI = true
    @State private var isAutoPlaying = false
    @State private var autoPlayTimer: Timer?
    @State private var transitionPhase: TransitionPhase = .visible

    private var exhibition: Exhibition? {
        let descriptor = FetchDescriptor<Exhibition>(
            predicate: #Predicate { $0.id == exhibitionID }
        )
        return try? modelContext.fetch(descriptor).first
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let exhibition, !exhibition.photos.isEmpty {
                // Photo display with transition
                photoDisplay(exhibition: exhibition)

                if showUI {
                    playerOverlay(exhibition: exhibition)
                }
            } else {
                emptyState
            }
        }
        .statusBarHidden(!showUI)
        .onTapGesture {
            withAnimation(RETheme.Anim.quickFade) {
                showUI.toggle()
            }
        }
        .gesture(swipeGesture)
        .onDisappear {
            stopAutoPlay()
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: - Photo Display

    @ViewBuilder
    private func photoDisplay(exhibition: Exhibition) -> some View {
        let photos = exhibition.photos

        if currentIndex >= 0 && currentIndex < photos.count {
            AsyncFullImage(fileName: photos[currentIndex].fileName)
                .id(currentIndex)
                .transition(transitionFor(exhibition.transitionStyle))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func transitionFor(_ style: TransitionStyle) -> AnyTransition {
        switch style {
        case .fade:
            .opacity
        case .slide:
            .asymmetric(
                insertion: .move(edge: .trailing),
                removal: .move(edge: .leading)
            )
        case .blur:
            .opacity.combined(with: .scale(scale: 1.02))
        case .dissolve:
            .opacity.animation(.easeInOut(duration: 0.6))
        }
    }

    // MARK: - Player Overlay

    private func playerOverlay(exhibition: Exhibition) -> some View {
        VStack {
            // Top bar
            HStack {
                Button {
                    stopAutoPlay()
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                }

                Spacer()

                VStack(spacing: 2) {
                    Text(exhibition.title)
                        .font(.reCaption)
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    if let note = exhibition.curatorNote {
                        Text(note)
                            .font(.reLabel)
                            .tracking(0.5)
                            .foregroundStyle(RETheme.Colors.textSecondary)
                            .lineLimit(1)
                    }
                }

                Spacer()

                // Auto play toggle
                Button {
                    if isAutoPlaying {
                        stopAutoPlay()
                    } else {
                        startAutoPlay(exhibition: exhibition)
                    }
                } label: {
                    Image(systemName: isAutoPlaying ? "pause" : "play")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                }
            }
            .padding(.horizontal, 8)
            .background(
                LinearGradient(
                    colors: [.black.opacity(0.7), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            )

            Spacer()

            // Bottom info + progress
            VStack(spacing: 12) {
                // Photo title
                if currentIndex < exhibition.photos.count {
                    let photo = exhibition.photos[currentIndex]
                    Text(photo.title)
                        .font(.reSubtitle)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, RETheme.Spacing.contentPadding)
                }

                // Progress dots
                HStack(spacing: 6) {
                    ForEach(0..<exhibition.photos.count, id: \.self) { index in
                        Circle()
                            .fill(index == currentIndex ? RETheme.Colors.accent : RETheme.Colors.textTertiary)
                            .frame(width: index == currentIndex ? 6 : 4, height: index == currentIndex ? 6 : 4)
                            .animation(RETheme.Anim.quickFade, value: currentIndex)
                    }
                }

                // Counter
                Text("\(currentIndex + 1) / \(exhibition.photos.count)")
                    .font(.reLabel)
                    .tracking(1)
                    .foregroundStyle(RETheme.Colors.textSecondary)
            }
            .padding(.bottom, 40)
            .background(
                LinearGradient(
                    colors: [.clear, .black.opacity(0.7)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            )
        }
        .transition(.opacity)
    }

    // MARK: - Swipe Gesture

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 50)
            .onEnded { value in
                guard let exhibition, !exhibition.photos.isEmpty else { return }
                let total = exhibition.photos.count

                if value.translation.width < -50 {
                    // Swipe left -> next
                    withAnimation(RETheme.Anim.mediumFade) {
                        currentIndex = min(currentIndex + 1, total - 1)
                    }
                } else if value.translation.width > 50 {
                    // Swipe right -> previous
                    withAnimation(RETheme.Anim.mediumFade) {
                        currentIndex = max(currentIndex - 1, 0)
                    }
                }
            }
    }

    // MARK: - Auto Play

    private func startAutoPlay(exhibition: Exhibition) {
        let interval = exhibition.autoPlayInterval ?? 5.0
        isAutoPlaying = true

        autoPlayTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in
            Task { @MainActor in
                guard let exhibition = self.exhibition,
                      !exhibition.photos.isEmpty else { return }
                let total = exhibition.photos.count

                withAnimation(RETheme.Anim.mediumFade) {
                    if currentIndex < total - 1 {
                        currentIndex += 1
                    } else {
                        currentIndex = 0
                    }
                }
            }
        }
    }

    private func stopAutoPlay() {
        isAutoPlaying = false
        autoPlayTimer?.invalidate()
        autoPlayTimer = nil
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "rectangle.stack")
                .font(.system(size: 48, weight: .ultraLight))
                .foregroundStyle(RETheme.Colors.textTertiary)

            Text("NO PHOTOS IN EXHIBITION")
                .reLabelStyle()
        }
    }
}

private enum TransitionPhase {
    case visible, hidden
}
