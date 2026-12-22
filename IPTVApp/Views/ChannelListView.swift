import SwiftUI

/// Orta sütun: seçili kategorinin kanal listesi, arama ve favori düğmeleri.
struct ChannelListView: View {
    @Bindable var store: PlaylistStore
    let onUnlockRequest: () -> Void

    var body: some View {
        Group {
            if store.playlists.isEmpty {
                ContentUnavailableView {
                    Label {
                        Text("Henüz liste yok")
                    } icon: {
                        BrandLogo()
                            .frame(width: 96, height: 96)
                    }
                } description: {
                    Text("Araç çubuğundaki + düğmesiyle bir M3U listesi ekleyin.")
                }
            } else if let group = store.groupFilter, store.parental.isHidden(group: group) {
                ContentUnavailableView {
                    Label("Kilitli kategori", systemImage: "lock.fill")
                } description: {
                    Text("Bu kategoriyi görmek için PIN girin.")
                } actions: {
                    Button("PIN ile Aç", action: onUnlockRequest)
                }
            } else if store.visibleChannels.isEmpty {
                emptyState
            } else {
                channelList
            }
        }
        .searchable(text: $store.searchText, prompt: "Kanal ara")
        .navigationTitle(store.selection.title)
        .navigationSubtitle(subtitle)
        .overlay(alignment: .bottom) {
            if let error = store.refreshError {
                Text(error)
                    .font(.callout)
                    .padding(10)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
                    .padding(.bottom, 12)
            }
        }
        .overlay {
            if store.isLoading {
                ProgressView("Liste yükleniyor…")
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
            }
        }
    }

    private var subtitle: String {
        var text = "\(store.visibleChannels.count) kanal"
        if let date = store.lastRefreshDate {
            text += " · \(date.formatted(date: .omitted, time: .shortened)) güncellendi"
        }
        return text
    }

    @ViewBuilder
    private var emptyState: some View {
        if !store.searchText.isEmpty {
            ContentUnavailableView.search(text: store.searchText)
        } else if store.selection == .recent {
            ContentUnavailableView(
                "Henüz izlenen kanal yok",
                systemImage: "clock",
                description: Text("İzlediğiniz kanallar burada görünecek.")
            )
        } else if store.selection == .favorites {
            ContentUnavailableView(
                "Henüz favori yok",
                systemImage: "star",
                description: Text("Kanal satırındaki yıldıza basarak favori ekleyin.")
            )
        } else {
            ContentUnavailableView(
                "Kanal yok",
                systemImage: "tray",
                description: Text("Bu kategoride gösterilecek kanal bulunmuyor.")
            )
        }
    }

    private var channelList: some View {
        // Numara yalnızca arama yokken gösterilir; rakam tuşları da bu sıraya göre çalışır.
        let channels = store.visibleChannels
        return List {
            ForEach(Array(channels.enumerated()), id: \.element.id) { index, channel in
                ChannelRow(
                    channel: channel,
                    number: store.searchText.isEmpty ? index + 1 : nil,
                    isPlaying: store.player.currentChannel?.url == channel.url,
                    isFavorite: store.isFavorite(channel),
                    onPlay: { store.play(channel) },
                    onToggleFavorite: { store.toggleFavorite(channel) }
                )
            }
        }
    }
}

private struct ChannelRow: View {
    let channel: Channel
    let number: Int?
    let isPlaying: Bool
    let isFavorite: Bool
    let onPlay: () -> Void
    let onToggleFavorite: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            if let number {
                Text("\(number)")
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(width: 34, alignment: .trailing)
            }

            Button(action: onPlay) {
                HStack(spacing: 12) {
                    logo
                    VStack(alignment: .leading, spacing: 2) {
                        Text(channel.name)
                            .font(.body)
                        if let group = channel.group {
                            Text(group)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    if isPlaying {
                        Image(systemName: "speaker.wave.2.fill")
                            .foregroundStyle(.tint)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button(action: onToggleFavorite) {
                Image(systemName: isFavorite ? "star.fill" : "star")
                    .foregroundStyle(isFavorite ? Color.yellow : Color.gray)
            }
            .buttonStyle(.plain)
            .help(isFavorite ? "Favorilerden çıkar" : "Favorilere ekle")
        }
        .padding(.vertical, 2)
    }

    private var logo: some View {
        AsyncImage(url: channel.logoURL) { image in
            image
                .resizable()
                .scaledToFit()
        } placeholder: {
            Image(systemName: "tv")
                .foregroundStyle(.secondary)
        }
        .frame(width: 40, height: 28)
    }
}
