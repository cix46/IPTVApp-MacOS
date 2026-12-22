import SwiftUI

/// Sol kenar çubuğu: liste seçimi, favoriler ve kategoriler.
struct SidebarView: View {
    @Bindable var store: PlaylistStore
    let onToggleLock: (String) -> Void
    let onChangePIN: () -> Void
    let onRename: () -> Void
    let onRemove: () -> Void

    var body: some View {
        List(selection: $store.selection) {
            if !store.playlists.isEmpty {
                Section("Liste") {
                    Picker("Liste", selection: $store.selectedPlaylistID) {
                        ForEach(store.playlists) { playlist in
                            Text(playlist.name).tag(Optional(playlist.id))
                        }
                    }
                    .labelsHidden()
                    .contextMenu {
                        Button("Adını Değiştir") {
                            onRename()
                        }
                        Button("Listeyi Kaldır", role: .destructive) {
                            onRemove()
                        }
                    }
                }

                Section("Kategoriler") {
                    Label("Tümü", systemImage: "square.grid.2x2")
                        .tag(CategorySelection.all)

                    Label("Favoriler", systemImage: "star")
                        .tag(CategorySelection.favorites)

                    Label("Son İzlenenler", systemImage: "clock")
                        .tag(CategorySelection.recent)

                    ForEach(store.selectedPlaylist?.groups ?? [], id: \.self) { group in
                        groupRow(group)
                            .tag(CategorySelection.group(group))
                    }
                }
            }
        }
        .navigationSplitViewColumnWidth(min: 180, ideal: 220)
    }

    private func groupRow(_ group: String) -> some View {
        HStack {
            Text(group)
            if store.parental.isLocked(group) {
                Image(systemName: "lock.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .contextMenu {
            Button(store.parental.isLocked(group) ? "Kilidi Kaldır" : "Kilitle") {
                onToggleLock(group)
            }
            Button("PIN'i Değiştir") {
                onChangePIN()
            }
        }
    }
}
