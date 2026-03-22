import UIKit
import PDFKit
import SwiftData

actor DocumentStorageService {
    static let shared = DocumentStorageService()

    private let fileManager = FileManager.default

    private var documentsDirectory: URL {
        let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appending(path: "Documents", directoryHint: .isDirectory)
        try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private var coversDirectory: URL {
        let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appending(path: "Covers", directoryHint: .isDirectory)
        try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    // MARK: - Save

    func saveDocument(_ data: Data, fileName: String) throws {
        let url = documentsDirectory.appending(path: fileName)
        try data.write(to: url)
    }

    func saveCover(_ data: Data, fileName: String) throws {
        let url = coversDirectory.appending(path: fileName)
        try data.write(to: url)
    }

    // MARK: - Load

    func documentURL(fileName: String) -> URL {
        documentsDirectory.appending(path: fileName)
    }

    func coverURL(fileName: String) -> URL {
        coversDirectory.appending(path: fileName)
    }

    func loadCover(fileName: String) -> UIImage? {
        let url = coversDirectory.appending(path: fileName)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    // MARK: - Delete

    func deleteDocument(fileName: String) {
        let url = documentsDirectory.appending(path: fileName)
        try? fileManager.removeItem(at: url)
    }

    func deleteCover(fileName: String) {
        let url = coversDirectory.appending(path: fileName)
        try? fileManager.removeItem(at: url)
    }

    // MARK: - PDF Utilities

    func extractPDFCover(from data: Data) -> Data? {
        guard let document = PDFDocument(data: data),
              let page = document.page(at: 0) else { return nil }

        let pageRect = page.bounds(for: .mediaBox)
        let scale: CGFloat = 600 / max(pageRect.width, pageRect.height)
        let renderSize = CGSize(
            width: pageRect.width * scale,
            height: pageRect.height * scale
        )

        let renderer = UIGraphicsImageRenderer(size: renderSize)
        let image = renderer.image { ctx in
            UIColor.black.setFill()
            ctx.fill(CGRect(origin: .zero, size: renderSize))

            ctx.cgContext.translateBy(x: 0, y: renderSize.height)
            ctx.cgContext.scaleBy(x: scale, y: -scale)
            page.draw(with: .mediaBox, to: ctx.cgContext)
        }
        return image.jpegData(compressionQuality: 0.85)
    }

    func pdfPageCount(from data: Data) -> Int {
        PDFDocument(data: data)?.pageCount ?? 0
    }

    // MARK: - Import

    /// Process a document file and return the data needed to create a Photobook model.
    /// The caller (on @MainActor) is responsible for inserting into ModelContext.
    func processDocument(from url: URL) throws -> ProcessedDocument {
        guard url.startAccessingSecurityScopedResource() else {
            throw ImportError.accessDenied
        }
        defer { url.stopAccessingSecurityScopedResource() }

        let data = try Data(contentsOf: url)
        let ext = url.pathExtension.lowercased()
        let title = url.deletingPathExtension().lastPathComponent

        let format: FileFormat
        switch ext {
        case "pdf": format = .pdf
        case "epub": format = .epub
        default: throw ImportError.unsupportedFormat
        }

        let fileName = UUID().uuidString + "." + ext
        let coverFileName = "cover_" + UUID().uuidString + ".jpg"

        // Save document file
        try saveDocument(data, fileName: fileName)

        // Extract cover + page count
        var pageCount = 0
        if format == .pdf {
            pageCount = pdfPageCount(from: data)
            if let coverData = extractPDFCover(from: data) {
                try saveCover(coverData, fileName: coverFileName)
            }
        } else if format == .epub {
            if let epubCover = EPubParserService.shared.extractCover(from: data) {
                try saveCover(epubCover, fileName: coverFileName)
            }
            pageCount = EPubParserService.shared.chapterCount(from: data)
        }

        return ProcessedDocument(
            title: title,
            fileName: fileName,
            coverFileName: coverFileName,
            fileFormat: format,
            pageCount: pageCount,
            fileSize: Int64(data.count)
        )
    }
}

struct ProcessedDocument: Sendable {
    let title: String
    let fileName: String
    let coverFileName: String
    let fileFormat: FileFormat
    let pageCount: Int
    let fileSize: Int64
}

enum ImportError: LocalizedError {
    case accessDenied
    case unsupportedFormat

    var errorDescription: String? {
        switch self {
        case .accessDenied: "Cannot access the selected file."
        case .unsupportedFormat: "Unsupported file format. Please use PDF or ePub."
        }
    }
}
