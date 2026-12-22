import Foundation

extension PlaylistLoader {

    /// Kaydedilmiş bir kaynaktan listeyi yeniden yükler.
    static func load(_ source: PlaylistSource) async throws -> [Channel] {
        switch source {
        case .remote(let url):
            return try await load(from: url)

        case .file(_, let bookmark):
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: bookmark,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            _ = url.startAccessingSecurityScopedResource()
            defer { url.stopAccessingSecurityScopedResource() }
            return try loadFile(at: url)
        }
    }
}
