import SwiftUI
import PDFKit
import SwiftData

struct PhotobookReaderView: View {
    let photobookID: UUID

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var showUI = true
    @State private var currentPage = 0
    @State private var totalPages = 0
    @State private var showThumbnails = false
    @State private var jumpToPage: Int?

    private var photobook: Photobook? {
        let descriptor = FetchDescriptor<Photobook>(
            predicate: #Predicate { $0.id == photobookID }
        )
        return try? modelContext.fetch(descriptor).first
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let photobook {
                if photobook.fileFormat == .pdf {
                    PDFReaderRepresentable(
                        fileName: photobook.fileName,
                        initialPage: photobook.lastReadPage,
                        currentPage: $currentPage,
                        totalPages: $totalPages,
                        jumpToPage: $jumpToPage
                    )
                    .ignoresSafeArea()
                } else {
                    EPubReaderView(photobookID: photobook.id)
                }

                if showUI {
                    readerOverlay(photobook: photobook)
                }
            }
        }
        .statusBarHidden(!showUI)
        .onTapGesture {
            withAnimation(RETheme.Anim.quickFade) {
                showUI.toggle()
            }
        }
        .onDisappear {
            saveProgress()
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: - Overlay

    private func readerOverlay(photobook: Photobook) -> some View {
        VStack {
            // Top bar
            HStack {
                Button {
                    saveProgress()
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .medium))
                        .frame(width: 40, height: 40)
                }
                .tint(.white)
                .glassEffect(.regular.interactive())

                Spacer()

                VStack(spacing: 2) {
                    Text(photobook.title)
                        .font(.reCaption)
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Text(photobook.fileFormat.displayName)
                        .font(.reLabel)
                        .tracking(1)
                        .foregroundStyle(RETheme.Colors.textSecondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .glassEffect(.regular)

                Spacer()

                Button {
                    photobook.isFavorite.toggle()
                } label: {
                    Image(systemName: photobook.isFavorite ? "heart.fill" : "heart")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(photobook.isFavorite ? RETheme.Colors.accent : .white)
                        .frame(width: 40, height: 40)
                }
                .tint(.white)
                .glassEffect(.regular.interactive())
            }
            .padding(.horizontal, 8)

            Spacer()

            // Bottom bar
            if totalPages > 0 {
                VStack(spacing: 8) {
                    // Thumbnail strip (when expanded)
                    if showThumbnails {
                        PDFThumbnailStrip(
                            fileName: photobook.fileName,
                            totalPages: totalPages,
                            currentPage: currentPage,
                            onSelect: { page in
                                jumpToPage = page
                                withAnimation { showThumbnails = false }
                            }
                        )
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    // Progress bar + thumbnail toggle
                    HStack(spacing: 12) {
                        // Progress bar
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Rectangle()
                                    .fill(RETheme.Colors.backgroundTertiary)
                                    .frame(height: 2)
                                Rectangle()
                                    .fill(RETheme.Colors.accent)
                                    .frame(
                                        width: geo.size.width * CGFloat(currentPage + 1) / CGFloat(totalPages),
                                        height: 2
                                    )
                            }
                        }
                        .frame(height: 2)

                        // Page number
                        Text("\(currentPage + 1)/\(totalPages)")
                            .font(.reLabel)
                            .tracking(1)
                            .foregroundStyle(RETheme.Colors.textSecondary)
                            .fixedSize()

                        // Thumbnail toggle
                        Button {
                            withAnimation(RETheme.Anim.mediumFade) {
                                showThumbnails.toggle()
                            }
                        } label: {
                            Image(systemName: showThumbnails ? "rectangle.grid.1x2.fill" : "rectangle.grid.1x2")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(.white)
                                .frame(width: 32, height: 32)
                        }
                    }
                    .padding(.horizontal, RETheme.Spacing.contentPadding)
                }
                .padding(.bottom, 12)
                .background(
                    LinearGradient(
                        colors: [.clear, .black.opacity(0.7)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .ignoresSafeArea()
                )
            }
        }
        .transition(.opacity)
    }

    private func saveProgress() {
        guard let photobook else { return }
        photobook.lastReadPage = currentPage
    }
}

// MARK: - Thumbnail Strip

struct PDFThumbnailStrip: View {
    let fileName: String
    let totalPages: Int
    let currentPage: Int
    let onSelect: (Int) -> Void

    @State private var thumbnails: [Int: UIImage] = [:]

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 4) {
                    ForEach(0..<totalPages, id: \.self) { page in
                        thumbnailItem(page: page)
                            .id(page)
                            .onTapGesture { onSelect(page) }
                    }
                }
                .padding(.horizontal, RETheme.Spacing.contentPadding)
            }
            .frame(height: 100)
            .onAppear {
                proxy.scrollTo(currentPage, anchor: .center)
            }
            .onChange(of: currentPage) { _, newPage in
                withAnimation { proxy.scrollTo(newPage, anchor: .center) }
            }
        }
        .task { await loadVisibleThumbnails() }
    }

    private func thumbnailItem(page: Int) -> some View {
        ZStack {
            if let thumb = thumbnails[page] {
                Image(uiImage: thumb)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                RETheme.Colors.backgroundSecondary
            }
        }
        .frame(width: 60, height: 90)
        .clipped()
        .overlay {
            if page == currentPage {
                RoundedRectangle(cornerRadius: 1)
                    .stroke(RETheme.Colors.accent, lineWidth: 2)
            }
        }
    }

    private func loadVisibleThumbnails() async {
        let url = await DocumentStorageService.shared.documentURL(fileName: fileName)
        guard let doc = PDFDocument(url: url) else { return }

        for page in 0..<min(totalPages, 200) {
            guard let pdfPage = doc.page(at: page) else { continue }
            let pageRect = pdfPage.bounds(for: .mediaBox)
            let scale: CGFloat = 90 / pageRect.height
            let size = CGSize(width: pageRect.width * scale, height: 90)

            let renderer = UIGraphicsImageRenderer(size: size)
            let img = renderer.image { ctx in
                UIColor.black.setFill()
                ctx.fill(CGRect(origin: .zero, size: size))
                ctx.cgContext.translateBy(x: 0, y: size.height)
                ctx.cgContext.scaleBy(x: scale, y: -scale)
                pdfPage.draw(with: .mediaBox, to: ctx.cgContext)
            }

            await MainActor.run {
                thumbnails[page] = img
            }

            // Yield to avoid blocking
            if page % 10 == 9 {
                try? await Task.sleep(for: .milliseconds(10))
            }
        }
    }
}

// MARK: - PDFKit UIViewRepresentable

struct PDFReaderRepresentable: UIViewRepresentable {
    let fileName: String
    let initialPage: Int
    @Binding var currentPage: Int
    @Binding var totalPages: Int
    @Binding var jumpToPage: Int?

    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        container.backgroundColor = .black

        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePage
        pdfView.displayDirection = .horizontal
        pdfView.usePageViewController(true)
        pdfView.backgroundColor = .black
        pdfView.pageShadowsEnabled = false
        pdfView.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(pdfView)
        NSLayoutConstraint.activate([
            pdfView.topAnchor.constraint(equalTo: container.topAnchor),
            pdfView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            pdfView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            pdfView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
        ])

        // Left/right tap zones
        let leftTap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tapLeft))
        let leftZone = UIView()
        leftZone.translatesAutoresizingMaskIntoConstraints = false
        leftZone.addGestureRecognizer(leftTap)
        container.addSubview(leftZone)

        let rightTap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tapRight))
        let rightZone = UIView()
        rightZone.translatesAutoresizingMaskIntoConstraints = false
        rightZone.addGestureRecognizer(rightTap)
        container.addSubview(rightZone)

        NSLayoutConstraint.activate([
            leftZone.topAnchor.constraint(equalTo: container.topAnchor, constant: 80),
            leftZone.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -80),
            leftZone.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            leftZone.widthAnchor.constraint(equalTo: container.widthAnchor, multiplier: 0.3),

            rightZone.topAnchor.constraint(equalTo: container.topAnchor, constant: 80),
            rightZone.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -80),
            rightZone.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            rightZone.widthAnchor.constraint(equalTo: container.widthAnchor, multiplier: 0.3),
        ])

        context.coordinator.pdfView = pdfView

        Task {
            let url = await DocumentStorageService.shared.documentURL(fileName: fileName)
            if let doc = PDFDocument(url: url) {
                await MainActor.run {
                    pdfView.document = doc
                    totalPages = doc.pageCount
                    if initialPage > 0, let page = doc.page(at: initialPage) {
                        pdfView.go(to: page)
                    }
                }
            }
        }

        NotificationCenter.default.addObserver(
            context.coordinator,
            selector: #selector(Coordinator.pageChanged(_:)),
            name: .PDFViewPageChanged,
            object: pdfView
        )

        return container
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        if let page = jumpToPage, let pdfView = context.coordinator.pdfView,
           let doc = pdfView.document, let target = doc.page(at: page) {
            pdfView.go(to: target)
            DispatchQueue.main.async { jumpToPage = nil }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(currentPage: $currentPage)
    }

    class Coordinator: NSObject {
        @Binding var currentPage: Int
        weak var pdfView: PDFView?

        init(currentPage: Binding<Int>) {
            _currentPage = currentPage
        }

        @MainActor
        @objc func pageChanged(_ notification: Notification) {
            guard let pdfView = notification.object as? PDFView,
                  let current = pdfView.currentPage,
                  let doc = pdfView.document else { return }
            currentPage = doc.index(for: current)
        }

        @MainActor
        @objc func tapLeft() {
            guard let pdfView, pdfView.canGoToPreviousPage else { return }
            pdfView.goToPreviousPage(nil)
        }

        @MainActor
        @objc func tapRight() {
            guard let pdfView, pdfView.canGoToNextPage else { return }
            pdfView.goToNextPage(nil)
        }
    }
}

// MARK: - ePub Reader (WKWebView based)

import WebKit

struct EPubReaderView: View {
    let photobookID: UUID

    var body: some View {
        // Placeholder for ePub - shows extracted chapters via WKWebView
        VStack(spacing: 16) {
            Image(systemName: "book")
                .font(.system(size: 48, weight: .ultraLight))
                .foregroundStyle(RETheme.Colors.textTertiary)

            Text("EPUB READER")
                .reLabelStyle()

            Text("ePub reading support")
                .font(.reCaption)
                .foregroundStyle(RETheme.Colors.textSecondary)
        }
    }
}
