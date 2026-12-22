import Foundation

/// Bir listenin nereden geldiği. Uygulama yeniden açıldığında listeleri
/// yeniden yüklemek için kalıcı olarak saklanır.
enum PlaylistSource: Codable, Hashable {
    case remote(URL)
    /// Yerel dosya. Erişim, güvenlik kapsamlı yer imi (bookmark) ile yeniden kurulur.
    case file(name: String, bookmark: Data)

    var displayName: String {
        switch self {
        case .remote(let url):
            return url.host.map { $0 + url.path } ?? url.absoluteString
        case .file(let name, _):
            return name
        }
    }

    /// Kayıtlar arasında kimlik olarak kullanılan anahtar.
    var key: String {
        switch self {
        case .remote(let url):
            return url.absoluteString
        case .file(let name, _):
            return "file:" + name
        }
    }

    /// Kullanıcının seçtiği yerel dosyadan kalıcı bir kaynak oluşturur.
    static func makeFile(at url: URL) throws -> PlaylistSource {
        let bookmark = try url.bookmarkData(
            options: .withSecurityScope,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        return .file(name: url.lastPathComponent, bookmark: bookmark)
    }
}
