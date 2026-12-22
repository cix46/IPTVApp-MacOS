import Foundation

/// Kullanıcı tercihleri ve listelerin kalıcı kaydı (UserDefaults).
enum Preferences {

    private static let defaults = UserDefaults.standard

    private enum Key {
        static let sources = "playlistSources"
        static let lastPlaylistSource = "lastPlaylistSource"
        static let lastChannelURL = "lastChannelURL"
        static let favoriteURLs = "favoriteChannelURLs"
        static let lockedGroups = "lockedGroups"
        static let pinHash = "pinHash"
        static let pinSalt = "pinSalt"
        static let recentChannels = "recentChannels"
        static let playlistNames = "playlistNames"
    }

    /// Kullanıcının listelere verdiği özel adlar. Anahtar: kaynağın `key` değeri.
    static var playlistNames: [String: String] {
        get { defaults.dictionary(forKey: Key.playlistNames) as? [String: String] ?? [:] }
        set { defaults.set(newValue, forKey: Key.playlistNames) }
    }

    /// Son izlenen kanallar, en yeni başta. En fazla 30 kayıt.
    static var recentChannels: [Channel] {
        get { read([Channel].self, Key.recentChannels) ?? [] }
        set { write(newValue, Key.recentChannels) }
    }

    /// Eklenmiş listelerin kaynakları.
    static var sources: [PlaylistSource] {
        get { read([PlaylistSource].self, Key.sources) ?? [] }
        set { write(newValue, Key.sources) }
    }

    /// Son seçili liste.
    static var lastPlaylistSource: PlaylistSource? {
        get { read(PlaylistSource.self, Key.lastPlaylistSource) }
        set { write(newValue, Key.lastPlaylistSource) }
    }

    /// Son izlenen kanalın adresi.
    static var lastChannelURL: String? {
        get { defaults.string(forKey: Key.lastChannelURL) }
        set { defaults.set(newValue, forKey: Key.lastChannelURL) }
    }

    /// Favori kanalların adresleri.
    static var favoriteURLs: Set<String> {
        get { Set(defaults.stringArray(forKey: Key.favoriteURLs) ?? []) }
        set { defaults.set(Array(newValue), forKey: Key.favoriteURLs) }
    }

    /// Ebeveyn kilidi uygulanmış kategori adları.
    static var lockedGroups: Set<String> {
        get { Set(defaults.stringArray(forKey: Key.lockedGroups) ?? []) }
        set { defaults.set(Array(newValue), forKey: Key.lockedGroups) }
    }

    /// PIN'in özeti (hash). Düz metin PIN saklanmaz.
    static var pinHash: String? {
        get { defaults.string(forKey: Key.pinHash) }
        set { defaults.set(newValue, forKey: Key.pinHash) }
    }

    /// PIN özeti için rastgele tuz.
    static var pinSalt: String? {
        get { defaults.string(forKey: Key.pinSalt) }
        set { defaults.set(newValue, forKey: Key.pinSalt) }
    }

    // MARK: - Yardımcılar

    private static func read<T: Decodable>(_ type: T.Type, _ key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private static func write<T: Encodable>(_ value: T?, _ key: String) {
        guard let value, let data = try? JSONEncoder().encode(value) else {
            defaults.removeObject(forKey: key)
            return
        }
        defaults.set(data, forKey: key)
    }
}
