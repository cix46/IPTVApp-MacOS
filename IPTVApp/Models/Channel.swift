import Foundation

/// Bir M3U listesindeki tek bir kanal.
struct Channel: Identifiable, Hashable, Codable {
    let id: UUID
    let name: String
    let url: URL
    let group: String?
    let logoURL: URL?
    let tvgID: String?

    init(
        id: UUID = UUID(),
        name: String,
        url: URL,
        group: String? = nil,
        logoURL: URL? = nil,
        tvgID: String? = nil
    ) {
        self.id = id
        self.name = name
        self.url = url
        self.group = group
        self.logoURL = logoURL
        self.tvgID = tvgID
    }
}
