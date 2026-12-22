import Foundation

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

    static var playlistNames: [String: String] {
        get { defaults.dictionary(forKey: Key.playlistNames) as? [String: String] ?? [:] }
        set { defaults.set(newValue, forKey: Key.playlistNames) }
    }

    static var recentChannels: [Channel] {
        get { read([Channel].self, Key.recentChannels) ?? [] }
        set { write(newValue, Key.recentChannels) }
    }

    static var sources: [PlaylistSource] {
        get { read([PlaylistSource].self, Key.sources) ?? [] }
        set { write(newValue, Key.sources) }
    }

    static var lastPlaylistSource: PlaylistSource? {
        get { read(PlaylistSource.self, Key.lastPlaylistSource) }
        set { write(newValue, Key.lastPlaylistSource) }
    }

    static var lastChannelURL: String? {
        get { defaults.string(forKey: Key.lastChannelURL) }
        set { defaults.set(newValue, forKey: Key.lastChannelURL) }
    }

    static var favoriteURLs: Set<String> {
        get { Set(defaults.stringArray(forKey: Key.favoriteURLs) ?? []) }
        set { defaults.set(Array(newValue), forKey: Key.favoriteURLs) }
    }

    static var lockedGroups: Set<String> {
        get { Set(defaults.stringArray(forKey: Key.lockedGroups) ?? []) }
        set { defaults.set(Array(newValue), forKey: Key.lockedGroups) }
    }

    static var pinHash: String? {
        get { defaults.string(forKey: Key.pinHash) }
        set { defaults.set(newValue, forKey: Key.pinHash) }
    }

    static var pinSalt: String? {
        get { defaults.string(forKey: Key.pinSalt) }
        set { defaults.set(newValue, forKey: Key.pinSalt) }
    }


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
