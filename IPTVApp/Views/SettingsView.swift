import SwiftUI

/// Uygulama ayarları penceresi (⌘,).
struct SettingsView: View {
    @AppStorage(AppSettingKey.refreshIntervalMinutes) private var refreshInterval = 60
    @AppStorage(AppSettingKey.resumeOnLaunch) private var resumeOnLaunch = true

    var body: some View {
        Form {
            Section("Listeler") {
                Picker("Otomatik yenileme", selection: $refreshInterval) {
                    Text("Kapalı").tag(0)
                    Text("30 dakika").tag(30)
                    Text("1 saat").tag(60)
                    Text("3 saat").tag(180)
                }
                Text("Değişiklik, mevcut bekleme süresi bittikten sonra uygulanır.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Oynatma") {
                Toggle("Açılışta son kanaldan devam et", isOn: $resumeOnLaunch)
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .padding()
    }
}
