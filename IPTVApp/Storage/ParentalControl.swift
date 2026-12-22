import CryptoKit
import Foundation
import Observation

/// Kategori bazlı ebeveyn kilidi.
///
/// Kilitli kategoriler, PIN girilene kadar hiçbir yerde (kategori, "Tümü", arama,
/// favoriler, son izlenenler, kanal numarası) görünmez ve açılamaz. PIN yerel bir kilittir;
/// düz metin olarak saklanmaz, tuzlu SHA-256 özeti tutulur.
@MainActor
@Observable
final class ParentalControl {

    private(set) var lockedGroups: Set<String>
    private(set) var hasPIN: Bool
    /// Bu oturumda PIN girildi mi. Uygulama kapanınca sıfırlanır.
    private(set) var isUnlocked = false

    init() {
        lockedGroups = Preferences.lockedGroups
        hasPIN = Preferences.pinHash != nil
    }

    /// Bu kategori şu an gizli mi?
    func isHidden(group: String?) -> Bool {
        guard let group, lockedGroups.contains(group) else { return false }
        return !isUnlocked
    }

    func isLocked(_ group: String) -> Bool {
        lockedGroups.contains(group)
    }

    /// PIN'i ilk kez belirler. Oturum açık kalmaz; kilit hemen geçerli olur.
    func setPIN(_ pin: String) {
        store(pin)
        hasPIN = true
        isUnlocked = false
    }

    /// PIN doğruysa oturumu açar.
    func unlock(with pin: String) -> Bool {
        guard matches(pin) else { return false }
        isUnlocked = true
        return true
    }

    /// Mevcut PIN doğruysa yeni PIN'i kaydeder. Kilitli kategoriler kilitli kalır.
    func changePIN(old: String, new: String) -> Bool {
        guard matches(old) else { return false }
        store(new)
        isUnlocked = false
        return true
    }

    func relock() {
        isUnlocked = false
    }

    func toggleLock(_ group: String) {
        if lockedGroups.contains(group) {
            lockedGroups.remove(group)
        } else {
            lockedGroups.insert(group)
        }
        Preferences.lockedGroups = lockedGroups
    }

    // MARK: - Yardımcılar

    private func store(_ pin: String) {
        let salt = UUID().uuidString
        Preferences.pinSalt = salt
        Preferences.pinHash = Self.hash(pin, salt: salt)
    }

    private func matches(_ pin: String) -> Bool {
        guard
            let salt = Preferences.pinSalt,
            let stored = Preferences.pinHash
        else { return false }
        return Self.hash(pin, salt: salt) == stored
    }

    static func hash(_ pin: String, salt: String) -> String {
        SHA256.hash(data: Data((salt + pin).utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }
}
