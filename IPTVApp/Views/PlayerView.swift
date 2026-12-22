import AVKit
import SwiftUI

/// Sağ taraftaki oynatıcı. Kanal seçilmediyse bilgilendirme gösterir.
struct PlayerView: View {
    let player: PlayerController

    var body: some View {
        Group {
            if let channel = player.currentChannel {
                PlayerSurface(player: player.player)
                    .overlay(alignment: .topLeading) {
                        Text(channel.name)
                            .font(.headline)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.ultraThinMaterial, in: Capsule())
                            .padding(12)
                    }
                    .overlay(alignment: .bottom) {
                        if let message = player.errorMessage {
                            Text(message)
                                .font(.callout)
                                .padding(10)
                                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
                                .padding(.bottom, 24)
                        }
                    }
            } else {
                ContentUnavailableView(
                    "Bir kanal seçin",
                    systemImage: "play.tv",
                    description: Text("Ortadaki listeden bir kanala tıklayın ya da kanal numarasını tuşlayın.")
                )
            }
        }
        .frame(minWidth: 420, minHeight: 300)
    }
}

/// AVPlayerView'i sarar. Video, sahip olduğu alanın tamamına oturur.
struct PlayerSurface: NSViewRepresentable {
    let player: AVPlayer

    func makeNSView(context: Context) -> AVPlayerView {
        let view = AVPlayerView()
        view.player = player
        view.controlsStyle = .floating
        view.allowsPictureInPicturePlayback = true
        // Video, oran korunarak alanın tamamını kaplar (kenarlarda gerekirse siyah boşluk kalır).
        view.videoGravity = .resizeAspect
        // Doğal video boyutuna yapışmasın; SwiftUI'nin verdiği alanı doldursun.
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentHuggingPriority(.defaultLow, for: .vertical)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        return view
    }

    func updateNSView(_ view: AVPlayerView, context: Context) {
        if view.player !== player {
            view.player = player
        }
    }
}
