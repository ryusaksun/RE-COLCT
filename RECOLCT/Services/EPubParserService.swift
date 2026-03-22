import UIKit
import Foundation
import Compression

/// Lightweight ePub parser using a minimal ZIP reader.
/// ePub files are ZIP archives containing XHTML, images, and OPF metadata.
struct EPubParserService {
    static let shared = EPubParserService()

    // MARK: - Public API

    func extractCover(from data: Data) -> Data? {
        let reader = MiniZipReader(data: data)
        guard let entries = reader.entries() else { return nil }

        // Find OPF path from container.xml
        guard let containerData = reader.read(entry: "META-INF/container.xml", from: entries),
              let containerXML = String(data: containerData, encoding: .utf8),
              let opfPath = parseOPFPath(from: containerXML) else { return nil }

        // Read OPF
        guard let opfData = reader.read(entry: opfPath, from: entries),
              let opfXML = String(data: opfData, encoding: .utf8) else { return nil }

        let opfDir = (opfPath as NSString).deletingLastPathComponent

        // Find cover image href
        if let href = findCoverHref(in: opfXML) {
            let fullPath = opfDir.isEmpty ? href : opfDir + "/" + href
            if let imageData = reader.read(entry: fullPath, from: entries),
               UIImage(data: imageData) != nil {
                return resizeCover(imageData)
            }
        }

        // Fallback: try common cover filenames
        for entry in entries {
            let lower = entry.name.lowercased()
            if lower.contains("cover") && (lower.hasSuffix(".jpg") || lower.hasSuffix(".jpeg") || lower.hasSuffix(".png")) {
                if let imageData = reader.read(entry: entry.name, from: entries),
                   UIImage(data: imageData) != nil {
                    return resizeCover(imageData)
                }
            }
        }

        return nil
    }

    func chapterCount(from data: Data) -> Int {
        let reader = MiniZipReader(data: data)
        guard let entries = reader.entries(),
              let containerData = reader.read(entry: "META-INF/container.xml", from: entries),
              let containerXML = String(data: containerData, encoding: .utf8),
              let opfPath = parseOPFPath(from: containerXML),
              let opfData = reader.read(entry: opfPath, from: entries),
              let opfXML = String(data: opfData, encoding: .utf8) else { return 0 }

        return opfXML.components(separatedBy: "<itemref").count - 1
    }

    // MARK: - OPF Parsing

    private func parseOPFPath(from containerXML: String) -> String? {
        guard let range = containerXML.range(of: "full-path=\""),
              let end = containerXML[range.upperBound...].range(of: "\"") else { return nil }
        return String(containerXML[range.upperBound..<end.lowerBound])
    }

    private func findCoverHref(in opfXML: String) -> String? {
        // Look for <meta name="cover" content="ID"/>
        var coverId: String?
        if let nameRange = opfXML.range(of: "name=\"cover\"") {
            let searchStart = opfXML.index(nameRange.lowerBound, offsetBy: -80, limitedBy: opfXML.startIndex) ?? opfXML.startIndex
            let searchEnd = opfXML.index(nameRange.upperBound, offsetBy: 80, limitedBy: opfXML.endIndex) ?? opfXML.endIndex
            let snippet = String(opfXML[searchStart..<searchEnd])

            if let cRange = snippet.range(of: "content=\""),
               let cEnd = snippet[cRange.upperBound...].range(of: "\"") {
                coverId = String(snippet[cRange.upperBound..<cEnd.lowerBound])
            }
        }

        // Look for item with cover-image property or matching id
        for segment in opfXML.components(separatedBy: "<item ") {
            let isCover = segment.contains("properties=\"cover-image\"")
                || (coverId != nil && segment.contains("id=\"\(coverId!)\""))

            if isCover,
               let hRange = segment.range(of: "href=\""),
               let hEnd = segment[hRange.upperBound...].range(of: "\"") {
                return String(segment[hRange.upperBound..<hEnd.lowerBound])
            }
        }

        return nil
    }

    private func resizeCover(_ data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return data }
        let maxDim: CGFloat = 600
        let scale = maxDim / max(image.size.width, image.size.height)
        guard scale < 1.0 else { return data }

        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }.jpegData(compressionQuality: 0.85)
    }
}

// MARK: - Minimal ZIP Reader

/// Reads ZIP central directory to list and extract entries without third-party dependencies.
private struct MiniZipReader {
    struct Entry {
        let name: String
        let compressedSize: Int
        let uncompressedSize: Int
        let localHeaderOffset: Int
        let compressionMethod: UInt16
    }

    let data: Data

    /// Parse the ZIP central directory and return all entries.
    func entries() -> [Entry]? {
        guard data.count > 22 else { return nil }

        // Find End of Central Directory record (search backwards)
        var eocdOffset = -1
        let searchStart = max(0, data.count - 65557) // max comment size + EOCD
        for i in stride(from: data.count - 22, through: searchStart, by: -1) {
            if data[i] == 0x50 && data[i+1] == 0x4B && data[i+2] == 0x05 && data[i+3] == 0x06 {
                eocdOffset = i
                break
            }
        }
        guard eocdOffset >= 0 else { return nil }

        let entryCount = Int(readUInt16(at: eocdOffset + 10))
        var cdOffset = Int(readUInt32(at: eocdOffset + 16))
        var results: [Entry] = []

        for _ in 0..<entryCount {
            guard cdOffset + 46 <= data.count else { break }
            // Verify central directory signature
            guard data[cdOffset] == 0x50, data[cdOffset+1] == 0x4B,
                  data[cdOffset+2] == 0x01, data[cdOffset+3] == 0x02 else { break }

            let method = readUInt16(at: cdOffset + 10)
            let compSize = Int(readUInt32(at: cdOffset + 20))
            let uncompSize = Int(readUInt32(at: cdOffset + 24))
            let nameLen = Int(readUInt16(at: cdOffset + 28))
            let extraLen = Int(readUInt16(at: cdOffset + 30))
            let commentLen = Int(readUInt16(at: cdOffset + 32))
            let localOffset = Int(readUInt32(at: cdOffset + 42))

            let nameStart = cdOffset + 46
            guard nameStart + nameLen <= data.count else { break }
            let nameData = data[nameStart..<nameStart + nameLen]
            let name = String(data: nameData, encoding: .utf8) ?? ""

            results.append(Entry(
                name: name,
                compressedSize: compSize,
                uncompressedSize: uncompSize,
                localHeaderOffset: localOffset,
                compressionMethod: method
            ))

            cdOffset = nameStart + nameLen + extraLen + commentLen
        }

        return results
    }

    /// Read and decompress a specific entry.
    func read(entry name: String, from entries: [Entry]) -> Data? {
        guard let entry = entries.first(where: { $0.name == name }) else { return nil }
        return readEntry(entry)
    }

    private func readEntry(_ entry: Entry) -> Data? {
        let offset = entry.localHeaderOffset
        guard offset + 30 <= data.count else { return nil }
        // Verify local file header
        guard data[offset] == 0x50, data[offset+1] == 0x4B,
              data[offset+2] == 0x03, data[offset+3] == 0x04 else { return nil }

        let nameLen = Int(readUInt16(at: offset + 26))
        let extraLen = Int(readUInt16(at: offset + 28))
        let dataStart = offset + 30 + nameLen + extraLen
        let dataEnd = dataStart + entry.compressedSize

        guard dataEnd <= data.count else { return nil }
        let compressedData = data[dataStart..<dataEnd]

        if entry.compressionMethod == 0 {
            // Stored (no compression)
            return Data(compressedData)
        } else if entry.compressionMethod == 8 {
            // Deflate
            return decompressDeflate(Data(compressedData), uncompressedSize: entry.uncompressedSize)
        }
        return nil
    }

    private func decompressDeflate(_ input: Data, uncompressedSize: Int) -> Data? {
        guard uncompressedSize > 0 else { return Data() }

        var output = Data(count: uncompressedSize)
        let result = output.withUnsafeMutableBytes { outBuffer in
            input.withUnsafeBytes { inBuffer in
                guard let inPtr = inBuffer.baseAddress,
                      let outPtr = outBuffer.baseAddress else { return 0 }
                return compression_decode_buffer(
                    outPtr.assumingMemoryBound(to: UInt8.self), uncompressedSize,
                    inPtr.assumingMemoryBound(to: UInt8.self), input.count,
                    nil,
                    COMPRESSION_ZLIB
                )
            }
        }
        guard result > 0 else { return nil }
        output.count = result
        return output
    }

    // MARK: - Binary Helpers

    private func readUInt16(at offset: Int) -> UInt16 {
        data.withUnsafeBytes { ptr in
            ptr.load(fromByteOffset: offset, as: UInt16.self).littleEndian
        }
    }

    private func readUInt32(at offset: Int) -> UInt32 {
        data.withUnsafeBytes { ptr in
            ptr.load(fromByteOffset: offset, as: UInt32.self).littleEndian
        }
    }
}
