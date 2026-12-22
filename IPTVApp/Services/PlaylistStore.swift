import Foundation
import Observation

/// Sol ve orta sütunda seçilebilen kategori.
enum CategorySelection: Hashable {
    case all
    case favorites
    case recent
    case group(String)

    var title: String {
        switch self {
        case .all:
            return "Tümü"
        case .favorites:
            return "Favoriler"
        case .recent:
            return "Son İzlenenler"
        case .group(let name):
            return name
        }
    }
}

/// Listeleri, seçimi, favorileri, kilidi, yenilemeyi ve oynatıcıyı bir arada tutan ana durum nesnesi.
@MainActor
@Observable
final class PlaylistStore {

    private(set) var playlists: [Playlist] = []

    var selectedPlaylistID: Playlist.ID? {
        didSet {
            guard selectedPlaylistID != oldValue else { return }
            selection = .all
            Preferences.lastPlaylistSource = selectedPlaylist?.origin
        }
    }

    var selection: CategorySelection = .all
    var searchText = ""
    private(set) var isLoading = false
    private(set) var isRefreshing = false
    private(set) var lastRefreshDate: Date?
    /// Yenileme hataları. Ekleme penceresindeki `errorMessage`'dan ayrıdır.
    private(set) var refreshError: String?
    var errorMessage: String?
    private(set) var favoriteURLs: Set<String>
    /// Son izlenen kanallar, en yeni başta.
    private(set) var recentChannels: [Channel]

    let parental = ParentalControl()
    let player = PlayerController()

    @ObservationIgnored private var numberBuffer = ""
    @ObservationIgnored private var numberTask: Task<Void, Never>?
    @ObservationIgnored private var autoRefreshTask: Task<Void, Never>?

    init() {
        favoriteURLs = Preferences.favoriteURLs
        recentChannels = Preferences.recentChannels
    }

    // MARK: - Seçim ve görünen kanallar

    var selectedPlaylist: Playlist? {
        playlists.first { $0.id == selectedPlaylistID }
    }

    /// Seçili kategori bir kategori ise adı, değilse nil.
    var groupFilter: String? {
        if case .group(let name) = selection { return name }
        return nil
    }

    /// Seçime, aramaya ve ebeveyn kilidine göre görünen kanallar.
    var visibleChannels: [Channel] {
        let base: [Channel]
        switch selection {
        case .favorites:
            base = playlists
                .flatMap(\.channels)
                .filter { favoriteURLs.contains($0.url.absoluteString) }
        case .recent:
            base = recentChannels
        case .all, .group:
            base = selectedPlaylist?.channels ?? []
        }

        let lock = parental
        return Self.filter(base, group: groupFilter, search: searchText) { group in
            lock.isHidden(group: group)
        }
    }

    // MARK: - Liste ekleme, silme, geri yükleme

    func addPlaylist(from urlString: String) async {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard
            let url = URL(string: trimmed),
            let scheme = url.scheme?.lowercased(),
            scheme == "http" || scheme == "https"
        else {
            errorMessage = "Geçerli bir http veya https adresi girin."
            return
        }
        await run(source: .remote(url)) { try await PlaylistLoader.load(from: url) }
    }

    func addPlaylist(fileURL: URL) async {
        do {
            let source = try PlaylistSource.makeFile(at: fileURL)
            await run(source: source) { try PlaylistLoader.loadFile(at: fileURL) }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Listeyi kaldırır. Listedeki kanallar favorilerden de çıkar.
    func removePlaylist(_ id: Playlist.ID) {
        guard let removed = playlists.first(where: { $0.id == id }) else { return }
        playlists.removeAll { $0.id == id }
        Preferences.sources.removeAll { $0 == removed.origin }

        favoriteURLs.subtract(removed.channels.map { $0.url.absoluteString })
        Preferences.favoriteURLs = favoriteURLs

        var names = Preferences.playlistNames
        names[removed.origin.key] = nil
        Preferences.playlistNames = names

        if selectedPlaylistID == id {
            selectedPlaylistID = playlists.first?.id
        }
    }

    /// Listeye kendi adını verir. Boş bırakılırsa kaynak adresi gösterilir.
    func renamePlaylist(_ id: Playlist.ID, to newName: String) {
        guard let index = playlists.firstIndex(where: { $0.id == id }) else { return }
        let origin = playlists[index].origin
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)

        var names = Preferences.playlistNames
        names[origin.key] = trimmed.isEmpty ? nil : trimmed
        Preferences.playlistNames = names

        playlists[index] = Playlist(id: id, origin: origin, channels: playlists[index].channels)
    }

    /// Uygulama açılışında kayıtlı listeleri yükler, son kanalı devam ettirir ve otomatik yenilemeyi başlatır.
    func restore() async {
        guard playlists.isEmpty else { return }
        isLoading = true
        defer { isLoading = false }

        var failed: [String] = []
        for source in Preferences.sources {
            do {
                let channels = try await PlaylistLoader.load(source)
                playlists.append(Playlist(origin: source, channels: channels))
            } catch {
                failed.append(source.displayName)
            }
        }

        if !failed.isEmpty {
            errorMessage = "Şu listeler yüklenemedi: " + failed.joined(separator: ", ")
        }

        let last = Preferences.lastPlaylistSource
        selectedPlaylistID = playlists.first { $0.origin == last }?.id ?? playlists.first?.id
        lastRefreshDate = Date()
        resumeLastChannel()
        startAutoRefresh()
    }

    private func run(source: PlaylistSource, _ load: () async throws -> [Channel]) async {
        isLoading = true
        defer { isLoading = false }

        do {
            let channels = try await load()
            let playlist = Playlist(origin: source, channels: channels)
            playlists.append(playlist)
            if !Preferences.sources.contains(source) {
                Preferences.sources.append(source)
            }
            selectedPlaylistID = playlist.id
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func resumeLastChannel() {
        guard AppSettings.resumeOnLaunch() else { return }
        guard
            let last = Preferences.lastChannelURL,
            let channel = playlists.flatMap(\.channels).first(where: { $0.url.absoluteString == last }),
            !parental.isHidden(group: channel.group)
        else { return }

        player.play(channel)
    }

    // MARK: - Yenileme

    /// Seçili listeyi kaynağından yeniden çeker.
    func refreshSelected() async {
        guard let playlist = selectedPlaylist else { return }
        await refresh([playlist])
    }

    /// Tüm listeleri yeniden çeker.
    func refreshAll() async {
        await refresh(playlists)
    }

    /// Listeleri sırayla yeniler. Hata olursa eski kanallar korunur.
    /// Oynatılan kanal yenilemeden etkilenmez; yalnızca liste güncellenir.
    private func refresh(_ targets: [Playlist]) async {
        guard !targets.isEmpty, !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        var failed: [String] = []
        for playlist in targets {
            do {
                let channels = try await PlaylistLoader.load(playlist.origin)
                guard let index = playlists.firstIndex(where: { $0.id == playlist.id }) else { continue }
                playlists[index] = Playlist(id: playlist.id, origin: playlist.origin, channels: channels)
            } catch {
                failed.append(playlist.name)
            }
        }

        lastRefreshDate = Date()
        refreshError = failed.isEmpty ? nil : "Yenilenemedi: " + failed.joined(separator: ", ")
    }

    private func startAutoRefresh() {
        guard autoRefreshTask == nil else { return }
        autoRefreshTask = Task { [weak self] in
            while !Task.isCancelled {
                let minutes = AppSettings.refreshIntervalMinutes()
                // Kapalıyken de dakikada bir kontrol edilir; ayar değişikliği bu sayede yakalanır.
                let delay: Duration = minutes > 0 ? .seconds(minutes * 60) : .seconds(60)
                try? await Task.sleep(for: delay)
                guard minutes > 0 else { continue }
                guard let self, !Task.isCancelled else { return }
                await self.refreshAll()
            }
        }
    }

    // MARK: - Oynatma ve favoriler

    func play(_ channel: Channel) {
        player.play(channel)
        recordRecent(channel)
    }

    private func recordRecent(_ channel: Channel) {
        recentChannels.removeAll { $0.url == channel.url }
        recentChannels.insert(channel, at: 0)
        if recentChannels.count > 30 {
            recentChannels.removeLast(recentChannels.count - 30)
        }
        Preferences.recentChannels = recentChannels
    }

    func isFavorite(_ channel: Channel) -> Bool {
        favoriteURLs.contains(channel.url.absoluteString)
    }

    func toggleFavorite(_ channel: Channel) {
        let key = channel.url.absoluteString
        if favoriteURLs.contains(key) {
            favoriteURLs.remove(key)
        } else {
            favoriteURLs.insert(key)
        }
        Preferences.favoriteURLs = favoriteURLs
    }

    // MARK: - Kanal numarası ile geçiş

    /// Rakam tuşlarını biriktirir; kısa bir süre sonra o numaradaki kanalı açar.
    func handleDigit(_ digit: Character) {
        numberBuffer.append(digit)
        numberTask?.cancel()
        numberTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(1200))
            guard !Task.isCancelled else { return }
            self?.commitNumber()
        }
    }

    private func commitNumber() {
        let typed = numberBuffer
        numberBuffer = ""
        guard let number = Int(typed), number >= 1 else { return }

        let channels = visibleChannels
        guard number <= channels.count else { return }
        play(channels[number - 1])
    }

    // MARK: - Süzme

    /// Saf fonksiyon; test edilebilmesi için dışarıda tutuldu.
    static func filter(
        _ channels: [Channel],
        group: String?,
        search: String,
        isHidden: (String?) -> Bool = { _ in false }
    ) -> [Channel] {
        let query = search.trimmingCharacters(in: .whitespaces)
        return channels.filter { channel in
            if isHidden(channel.group) { return false }
            let matchesGroup = group == nil || channel.group == group
            let matchesSearch = query.isEmpty || channel.name.localizedCaseInsensitiveContains(query)
            return matchesGroup && matchesSearch
        }
    }
}
