import SwiftUI

/// Ana pencere. İki görünümü vardır:
/// - Normal: kategoriler, kanal listesi ve oynatıcı yan yana.
/// - Sinema: yalnızca oynatıcı, pencerenin ya da ekranın tamamını kaplar.
struct ContentView: View {
    @State private var store = PlaylistStore()
    @State private var showingAddSheet = false
    @State private var pinMode: PINSheet.Mode?
    @State private var pendingLockGroup: String?
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    @State private var cinemaMode = false
    @State private var mainWindow: NSWindow?
    @State private var renameTarget: Playlist?
    @State private var removalTarget: Playlist?

    var body: some View {
        Group {
            if cinemaMode {
                cinemaView
            } else {
                splitView
            }
        }
        .toolbar(cinemaMode ? .hidden : .visible, for: .windowToolbar)
        .toolbar {
            ToolbarItem {
                Button {
                    cinemaMode.toggle()
                } label: {
                    Label("Oynatıcıyı Büyüt", systemImage: "rectangle.expand.vertical")
                }
                .help("Oynatıcıyı pencereye yayar. Çıkmak için Esc")
            }
            ToolbarItem {
                Button {
                    toggleFullScreen()
                } label: {
                    Label("Tam Ekran", systemImage: "arrow.up.left.and.arrow.down.right")
                }
                .help("Tam ekran")
            }
            ToolbarItem {
                Button {
                    Task { await store.refreshSelected() }
                } label: {
                    Label("Yenile", systemImage: "arrow.clockwise")
                }
                .disabled(store.selectedPlaylist == nil || store.isRefreshing)
                .help("Seçili listeyi yeniden çeker")
            }
            ToolbarItem {
                Button {
                    showingAddSheet = true
                } label: {
                    Label("Liste Ekle", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            AddPlaylistSheet(store: store)
        }
        .sheet(item: $renameTarget) { playlist in
            RenamePlaylistSheet(playlist: playlist) { newName in
                store.renamePlaylist(playlist.id, to: newName)
            }
        }
        .confirmationDialog(
            "Bu liste kaldırılsın mı?",
            isPresented: isRemovalPresented,
            titleVisibility: .visible
        ) {
            Button("Kaldır", role: .destructive) {
                if let target = removalTarget {
                    store.removePlaylist(target.id)
                }
                removalTarget = nil
            }
            Button("İptal", role: .cancel) {
                removalTarget = nil
            }
        } message: {
            Text("\"\(removalTarget?.name ?? "")\" listesi kaldırılır. Bu listedeki kanallar favorilerden de çıkar.")
        }
        .sheet(isPresented: isPINSheetPresented, onDismiss: {
            pinMode = nil
            pendingLockGroup = nil
        }) {
            if let mode = pinMode {
                PINSheet(mode: mode, parental: store.parental) {
                    if let group = pendingLockGroup {
                        store.parental.toggleLock(group)
                        pendingLockGroup = nil
                    }
                }
            }
        }
        .onKeyPress(phases: .down) { press in
            // PIN veya ekleme penceresi açıkken rakamlar o pencereye gitmeli, kanal numarası olarak işlenmemeli.
            guard pinMode == nil, !showingAddSheet else { return .ignored }
            guard press.modifiers.isEmpty, let digit = press.characters.first, digit.isWholeNumber else {
                return .ignored
            }
            store.handleDigit(digit)
            return .handled
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willEnterFullScreenNotification)) { _ in
            cinemaMode = true
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didEnterFullScreenNotification)) { _ in
            // Yeşil düğme gibi uygulama dışı yollarla tam ekrana geçilirse de sinema modu açılsın.
            cinemaMode = true
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willExitFullScreenNotification)) { _ in
            cinemaMode = false
            columnVisibility = .all
        }
        .onExitCommand {
            handleExit()
        }
        .task {
            await store.restore()
        }
        .frame(minWidth: 1000, minHeight: 560)
        .background(WindowAccessor { window in
            mainWindow = window
        })
    }

    // MARK: - Görünümler

    private var splitView: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            SidebarView(
                store: store,
                onToggleLock: { group in requestToggleLock(group) },
                onChangePIN: { pinMode = .change },
                onRename: { renameTarget = store.selectedPlaylist },
                onRemove: { removalTarget = store.selectedPlaylist }
            )
        } content: {
            ChannelListView(store: store) {
                pinMode = .unlock
            }
        } detail: {
            PlayerView(player: store.player)
        }
        .safeAreaInset(edge: .bottom) {
            footer
        }
    }

    /// Yalnızca oynatıcı. Pencerenin tamamını kaplar, kenarlarda hiçbir şey kalmaz.
    private var cinemaView: some View {
        PlayerView(player: store.player)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black)
            .ignoresSafeArea()
            .overlay(alignment: .topTrailing) {
                Button(action: handleExit) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.white.opacity(0.6))
                }
                .buttonStyle(.plain)
                .padding(16)
                .help("Normal görünüme dön (Esc)")
            }
    }

    // MARK: - Eylemler

    /// Tam ekranda ise tam ekrandan çıkar; değilse sinema modundan çıkar.
    private func handleExit() {
        if let window = mainWindow, window.styleMask.contains(.fullScreen) {
            window.toggleFullScreen(nil)
        } else {
            cinemaMode = false
        }
    }

    /// Pencereyi macOS tam ekranına alır. Girerken sinema modunu doğrudan açar,
    /// böylece kenar çubuğu ve liste tam ekranda kalmaz.
    private func toggleFullScreen() {
        guard let window = mainWindow ?? NSApp.keyWindow ?? NSApp.windows.first(where: { $0.isVisible }) else { return }
        if !window.styleMask.contains(.fullScreen) {
            cinemaMode = true
        }
        window.toggleFullScreen(nil)
    }

    /// Kategoriyi kilitler veya kilidini kaldırır. PIN yoksa önce belirletilir.
    private func requestToggleLock(_ group: String) {
        if store.parental.hasPIN {
            store.parental.toggleLock(group)
        } else {
            pendingLockGroup = group
            pinMode = .setup
        }
    }

    private var isRemovalPresented: Binding<Bool> {
        Binding(
            get: { removalTarget != nil },
            set: { if !$0 { removalTarget = nil } }
        )
    }

    private var isPINSheetPresented: Binding<Bool> {
        Binding(
            get: { pinMode != nil },
            set: { if !$0 { pinMode = nil } }
        )
    }

    private var footer: some View {
        HStack(spacing: 8) {
            BrandLogo()
                .frame(height: 20)
            Text("Geliştirici:")
                .foregroundStyle(.secondary)
            Link("Çayır Bilişim", destination: URL(string: "https://www.cayirbilisim.com.tr")!)
                .font(.callout.weight(.semibold))
            Spacer()
        }
        .font(.callout)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.bar)
    }
}
