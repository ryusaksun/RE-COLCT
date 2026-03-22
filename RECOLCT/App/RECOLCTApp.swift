import SwiftUI
import SwiftData
import PDFKit

@main
struct RECOLCTApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
                .onAppear { seedOrphanedDocuments() }
        }
        .modelContainer(for: [
            Photo.self,
            Photobook.self,
            Exhibition.self,
            Photographer.self,
            Tag.self
        ])
    }

    /// Auto-detect document files without database records and create entries.
    @MainActor
    private func seedOrphanedDocuments() {
        let docsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let docFilesDir = docsURL.appending(path: "Documents")
        let coversDir = docsURL.appending(path: "Covers")

        guard let files = try? FileManager.default.contentsOfDirectory(at: docFilesDir, includingPropertiesForKeys: [.fileSizeKey]) else { return }

        guard let container = try? ModelContainer(for: Photo.self, Photobook.self, Exhibition.self, Photographer.self, Tag.self) else { return }
        let context = container.mainContext

        for file in files {
            let ext = file.pathExtension.lowercased()
            guard ext == "pdf" || ext == "epub" else { continue }

            let fileName = file.lastPathComponent
            let descriptor = FetchDescriptor<Photobook>(predicate: #Predicate { $0.fileName == fileName })
            guard (try? context.fetchCount(descriptor)) == 0 else { continue }

            let format: FileFormat = ext == "pdf" ? .pdf : .epub
            let attrs = try? FileManager.default.attributesOfItem(atPath: file.path())
            let fileSize = (attrs?[.size] as? Int64) ?? 0

            // Get page count for PDF
            var pageCount = 0
            if format == .pdf, let doc = PDFDocument(url: file) {
                pageCount = doc.pageCount
            }

            let uuidPart = fileName.replacingOccurrences(of: ".pdf", with: "").replacingOccurrences(of: ".epub", with: "")
            let info = knownBooks[uuidPart] ?? (title: "Untitled Photobook", author: nil, cover: nil)

            // Find or create Photographer
            var photographer: Photographer?
            if let authorName = info.author {
                let desc = FetchDescriptor<Photographer>(predicate: #Predicate { $0.name == authorName })
                if let existing = try? context.fetch(desc).first {
                    photographer = existing
                } else {
                    let p = Photographer(name: authorName)
                    context.insert(p)
                    photographer = p
                }
            }

            let book = Photobook(
                title: info.title,
                fileName: fileName,
                fileFormat: format,
                pageCount: pageCount,
                fileSize: fileSize
            )
            book.coverFileName = info.cover
            book.author = info.author
            book.photographer = photographer
            context.insert(book)
            try? context.save()
        }
    }

    private var knownBooks: [String: (title: String, author: String?, cover: String?)] {
        [
            "55C9EE52-511E-4E6B-B9D5-C9D3154BF274": ("中国的颜色", "布鲁诺·巴贝", "cover_3A7D4751-AFB4-4A96-A46B-553C98AE97DE.jpg"),
            "9EC61248-05ED-45E1-8FE3-5690341F4A0A": ("Uncommon Places", "Stephen Shore", "cover_39AF97BA-C988-4F24-8449-255D06479E99.jpg"),
            "00F5E778-CA73-43F4-A095-7E90DFA70075": ("街拍，我的信仰", "森山大道", "cover_0A81A907-4719-4BEC-9DA5-BDA83C523D55.jpg"),
        ]
    }
}
