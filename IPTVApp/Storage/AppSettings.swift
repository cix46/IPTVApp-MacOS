import Foundation

/// Ayarlar penceresindeki seçeneklerin UserDefaults anahtarları.
/// `@AppStorage` ile ayarlar ekranı ve `AppSettings` aynı anahtarları kullanır.
enum AppSettingKey {
    static let refreshIntervalMinutes = "refreshIntervalMinutes"
    static let resumeOnLaunch = "resumeOnLaunch"
}

/// Ayarları okuyan yardımcı. Varsayılanlar burada tanımlıdır.
enum AppSettings {

    /// Otomatik yenileme aralığı (dakika). 0 ise kapalı.
    static func refreshIntervalMinutes() -> Int {
        UserDefaults.standard.object(forKey: AppSettingKey.refreshIntervalMinutes) as? Int ?? 60
    }

    /// Açılışta son kanala devam edilsin mi.
    static func resumeOnLaunch() -> Bool {
        UserDefaults.standard.object(forKey: AppSettingKey.resumeOnLaunch) as? Bool ?? true
    }
}
