import SwiftUI

/// Listeye özel ad vermek için küçük pencere.
struct RenamePlaylistSheet: View {
    let playlist: Playlist
    let onSave: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text: String

    init(playlist: Playlist, onSave: @escaping (String) -> Void) {
        self.playlist = playlist
        self.onSave = onSave
        _text = State(initialValue: playlist.name)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Listeyi Yeniden Adlandır")
                .font(.title2.bold())

            TextField("Liste adı", text: $text)
                .textFieldStyle(.roundedBorder)
                .onSubmit(save)

            Text("Boş bırakırsanız liste adresiyle görünür.")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack {
                Spacer()
                Button("İptal") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Kaydet", action: save)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 380)
    }

    private func save() {
        onSave(text)
        dismiss()
    }
}
