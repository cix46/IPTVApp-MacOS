import SwiftUI

/// Yeni M3U listesi eklemek için açılan pencere (URL veya dosya).
struct AddPlaylistSheet: View {
    @Bindable var store: PlaylistStore
    @Environment(\.dismiss) private var dismiss
    @State private var urlText = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Liste Ekle")
                .font(.title2.bold())

            TextField("M3U adresi (https://…)", text: $urlText)
                .textFieldStyle(.roundedBorder)
                .onSubmit(addFromURL)

            if let errorMessage = store.errorMessage {
                Text(errorMessage)
                    .font(.callout)
                    .foregroundStyle(.red)
            }

            HStack {
                Button("Dosyadan Seç…", action: pickFile)
                    .disabled(store.isLoading)

                Spacer()

                Button("İptal") { dismiss() }
                    .keyboardShortcut(.cancelAction)

                Button("Ekle", action: addFromURL)
                    .keyboardShortcut(.defaultAction)
                    .disabled(urlText.trimmingCharacters(in: .whitespaces).isEmpty || store.isLoading)
            }
        }
        .padding(24)
        .frame(width: 460)
    }

    private func addFromURL() {
        Task {
            await store.addPlaylist(from: urlText)
            if store.errorMessage == nil { dismiss() }
        }
    }

    private func pickFile() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowsOtherFileTypes = true
        guard panel.runModal() == .OK, let url = panel.url else { return }

        Task {
            await store.addPlaylist(fileURL: url)
            if store.errorMessage == nil { dismiss() }
        }
    }
}
