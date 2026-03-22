import Foundation

enum FileFormat: String, Codable, CaseIterable {
    case pdf
    case epub

    var displayName: String {
        switch self {
        case .pdf: "PDF"
        case .epub: "ePub"
        }
    }

    var fileExtension: String {
        rawValue
    }
}
