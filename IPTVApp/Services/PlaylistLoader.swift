import Foundation

/// M3U listesini uzak adresten veya yerel dosyadan yükler.
enum PlaylistLoader {

    enum LoaderError: Error, LocalizedError {
        case undecodableText
        case badResponse(Int)

        var errorDescription: String? {
            switch self {
            case .undecodableText:
                return "Dosya metni okunamadı."
            case .badResponse(let code):
                return "Sunucu hata döndürdü (HTTP \(code))."
            }
        }
    }

    static func load(from url: URL) async throws -> [Channel] {
        let (data, response) = try await URLSession.shared.data(from: url)

        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw LoaderError.badResponse(http.statusCode)
        }
        return try M3UParser.parse(try decode(data))
    }

    static func loadFile(at url: URL) throws -> [Channel] {
        let data = try Data(contentsOf: url)
        return try M3UParser.parse(try decode(data))
    }

    /// Önce UTF-8, olmazsa Türkçe Windows kod sayfasını (1254) dener.
    private static func decode(_ data: Data) throws -> String {
        if let text = String(data: data, encoding: .utf8) {
            return text
        }
        if let text = String(data: data, encoding: .windowsCP1254) {
            return text
        }
        throw LoaderError.undecodableText
    }
}
