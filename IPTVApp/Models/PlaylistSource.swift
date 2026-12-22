import Foundation


enum PlaylistSource: Codable, Hashable {
    case remote(URL)
    case file(name: String, bookmark: Data)

    var displayName: String {
        switch self {
        case .remote(let url):
            return url.host.map { $0 + url.path } ?? url.absoluteString
        case .file(let name, _):
            return name
        }
    }

    var key: String {
        switch self {
        case .remote(let url):
            return url.absoluteString
        case .file(let name, _):
            return "file:" + name
        }
    }

    static func makeFile(at url: URL) throws -> PlaylistSource {
        let bookmark = try url.bookmarkData(
            options: .withSecurityScope,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        return .file(name: url.lastPathComponent, bookmark: bookmark)
    }
}
