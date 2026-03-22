import SwiftUI
import SwiftData

struct PhotoDetailView: View {
    let photoID: UUID
    let allPhotoIDs: [UUID]
    var namespace: Namespace.ID

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var currentIndex: Int = 0
    @State private var showUI = false
    @State private var showEditSheet = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            TabView(selection: $currentIndex) {
                ForEach(Array(allPhotoIDs.enumerated()), id: \.element) { index, id in
                    ZoomablePhotoView(photoID: id)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            if showUI {
                overlayUI
            }
        }
        .onTapGesture {
            withAnimation(RETheme.Anim.quickFade) {
                showUI.toggle()
            }
        }
        .background(Color.black)
        .navigationBarHidden(true)
        .statusBarHidden(!showUI)
        .onAppear {
            if let idx = allPhotoIDs.firstIndex(of: photoID) {
                currentIndex = idx
            }
            // Delay UI to let zoom transition complete
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                withAnimation(RETheme.Anim.quickFade) {
                    showUI = true
                }
            }
        }
        .sheet(isPresented: $showEditSheet) {
            if let photo = currentPhoto {
                NavigationStack {
                    PhotoEditSheet(photo: photo)
                }
            }
        }
    }

    // MARK: - Overlay UI

    @ViewBuilder
    private var overlayUI: some View {
        VStack {
            // Top bar
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .medium))
                        .frame(width: 40, height: 40)
                }
                .tint(.white)
                .glassEffect(.regular.interactive())

                Spacer()

                if let photo = currentPhoto {
                    Button {
                        showEditSheet = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 16, weight: .medium))
                            .frame(width: 40, height: 40)
                    }
                    .tint(.white)
                .glassEffect(.regular.interactive())

                    Button {
                        photo.isFavorite.toggle()
                    } label: {
                        Image(systemName: photo.isFavorite ? "heart.fill" : "heart")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(photo.isFavorite ? RETheme.Colors.accent : .white)
                            .frame(width: 40, height: 40)
                    }
                    .tint(.white)
                .glassEffect(.regular.interactive())
                }
            }
            .padding(.horizontal, 8)

            Spacer()
        }
        .transition(.opacity)
    }

    // MARK: - Helpers

    private var currentPhoto: Photo? {
        guard currentIndex >= 0, currentIndex < allPhotoIDs.count else { return nil }
        let id = allPhotoIDs[currentIndex]
        let descriptor = FetchDescriptor<Photo>(
            predicate: #Predicate { $0.id == id }
        )
        return try? modelContext.fetch(descriptor).first
    }
}

// MARK: - Zoomable Photo

struct ZoomablePhotoView: View {
    let photoID: UUID

    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    @Environment(\.modelContext) private var modelContext

    private var photo: Photo? {
        let descriptor = FetchDescriptor<Photo>(
            predicate: #Predicate { $0.id == photoID }
        )
        return try? modelContext.fetch(descriptor).first
    }

    var body: some View {
        GeometryReader { geo in
            if let photo {
                AsyncFullImage(fileName: photo.fileName)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .scaleEffect(scale)
                    .offset(offset)
                    .gesture(magnifyGesture)
                    .simultaneousGesture(scale > 1.0 ? dragGesture : nil)
                    .onTapGesture(count: 2) {
                        withAnimation(RETheme.Anim.heroSpring) {
                            if scale > 1.0 {
                                scale = 1.0
                                offset = .zero
                            } else {
                                scale = 3.0
                            }
                            lastScale = scale
                            lastOffset = offset
                        }
                    }
            }
        }
    }

    private var magnifyGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let newScale = lastScale * value.magnification
                scale = min(max(newScale, 1.0), 5.0)
            }
            .onEnded { _ in
                lastScale = scale
                if scale <= 1.0 {
                    withAnimation(RETheme.Anim.heroSpring) {
                        offset = .zero
                        lastOffset = .zero
                    }
                }
            }
    }

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                guard scale > 1.0 else { return }
                offset = CGSize(
                    width: lastOffset.width + value.translation.width,
                    height: lastOffset.height + value.translation.height
                )
            }
            .onEnded { _ in
                lastOffset = offset
            }
    }
}
