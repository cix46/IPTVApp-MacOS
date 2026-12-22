import Foundation

/// Kullanıcının eklediği bir M3U listesi.
struct Playlist: Identifiable, Hashable {
    let id: UUID
    let origin: PlaylistSource
    let name: String
    let channels: [Channel]

    init(id: UUID = UUID(), origin: PlaylistSource, channels: [Channel]) {
        self.id = id
        self.origin = origin
        self.channels = channels
        // Kullanıcı özel bir ad verdiyse onu, yoksa kaynağın adını kullan.
        self.name = Preferences.playlistNames[origin.key] ?? origin.displayName
    }

    /// Listedeki kategoriler, alfabetik sırayla.
    var groups: [String] {
        Set(channels.compactMap(\.group))
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }
}
