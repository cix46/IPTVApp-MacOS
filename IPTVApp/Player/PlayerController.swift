import AVFoundation
import Foundation
import Observation

/// AVPlayer'ı saran, SwiftUI'ye durum sağlayan oynatıcı.
///
/// Yayın oynarken ekranın kararmasını ve kilit ekranına geçmesini engeller.
/// Duraklatıldığında bu engel kaldırılır, böylece Mac normal şekilde uyuyabilir.
@MainActor
@Observable
final class PlayerController {

    let player = AVPlayer()
    private(set) var currentChannel: Channel?
    private(set) var errorMessage: String?

    @ObservationIgnored private var statusObservation: NSKeyValueObservation?
    @ObservationIgnored private var timeControlObservation: NSKeyValueObservation?
    @ObservationIgnored private var sleepActivity: NSObjectProtocol?

    init() {
        timeControlObservation = player.observe(\.timeControlStatus, options: [.new]) { [weak self] observed, _ in
            let status = observed.timeControlStatus
            Task { @MainActor in
                self?.updateSleepPrevention(for: status)
            }
        }
    }

    func play(_ channel: Channel) {
        currentChannel = channel
        errorMessage = nil
        Preferences.lastChannelURL = channel.url.absoluteString

        let item = AVPlayerItem(url: channel.url)
        statusObservation = item.observe(\.status, options: [.new]) { [weak self] observed, _ in
            guard observed.status == .failed else { return }
            let reason = observed.error?.localizedDescription ?? "bilinmeyen hata"
            Task { @MainActor in
                self?.errorMessage = "Yayın açılamadı: \(reason)"
            }
        }

        player.replaceCurrentItem(with: item)
        player.play()
    }

    /// Yayın oynarken ekran uykusunu ve kilit ekranını engeller; duraklayınca serbest bırakır.
    private func updateSleepPrevention(for status: AVPlayer.TimeControlStatus) {
        if status == .paused {
            if let activity = sleepActivity {
                ProcessInfo.processInfo.endActivity(activity)
                sleepActivity = nil
            }
        } else if sleepActivity == nil {
            sleepActivity = ProcessInfo.processInfo.beginActivity(
                options: [.idleDisplaySleepDisabled, .idleSystemSleepDisabled],
                reason: "Canlı yayın izleniyor"
            )
        }
    }
}
