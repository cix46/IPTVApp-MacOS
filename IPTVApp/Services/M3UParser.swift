import Foundation

enum M3UParserError: Error, LocalizedError {
    case emptyContent
    case noChannelsFound

    var errorDescription: String? {
        switch self {
        case .emptyContent:
            return "Liste boş."
        case .noChannelsFound:
            return "Listede geçerli bir kanal bulunamadı. Dosyanın M3U formatında olduğundan emin olun."
        }
    }
}

/// M3U / M3U8 metnini `Channel` dizisine çevirir.
///
/// Desteklenen etiketler:
/// - `#EXTINF` satırındaki `group-title`, `tvg-logo`, `tvg-id` özellikleri
/// - Virgülden sonraki kanal adı
/// Bilinmeyen `#` satırları yok sayılır.
struct M3UParser {

    private struct PendingInfo {
        var name: String?
        var group: String?
        var logo: URL?
        var tvgID: String?
    }

    private static let attributeRegex: NSRegularExpression = {
        // Örnek: tvg-logo="http://..." group-title="Haberler"
        try! NSRegularExpression(pattern: #"([A-Za-z0-9_-]+)="([^"]*)""#)
    }()

    static func parse(_ text: String) throws -> [Channel] {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw M3UParserError.emptyContent }

        // UTF-8 BOM varsa temizle
        let content = trimmed.hasPrefix("\u{FEFF}") ? String(trimmed.dropFirst()) : trimmed

        var channels: [Channel] = []
        var pending: PendingInfo?

        for rawLine in content.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty else { continue }

            if line.hasPrefix("#EXTINF") {
                pending = parseExtInf(line)
            } else if line.hasPrefix("#") {
                continue
            } else {
                // Bu bir medya adresi satırı
                guard let url = URL(string: line), url.scheme != nil else {
                    pending = nil
                    continue
                }
                let info = pending ?? PendingInfo()
                let displayName = info.name?.nonEmpty ?? url.lastPathComponent

                channels.append(
                    Channel(
                        name: displayName,
                        url: url,
                        group: info.group?.nonEmpty,
                        logoURL: info.logo,
                        tvgID: info.tvgID?.nonEmpty
                    )
                )
                pending = nil
            }
        }

        guard !channels.isEmpty else { throw M3UParserError.noChannelsFound }
        return channels
    }

    // MARK: - Yardımcılar

    /// `#EXTINF:-1 tvg-id="..." group-title="...",Kanal Adı` satırını çözer.
    private static func parseExtInf(_ line: String) -> PendingInfo {
        var info = PendingInfo()

        // Kanal adı: son virgülden sonrası
        if let commaRange = line.range(of: ",", options: .backwards) {
            info.name = String(line[commaRange.upperBound...]).trimmingCharacters(in: .whitespaces)
        }

        // Özellikler: virgülden önceki kısım
        let headerEnd = line.range(of: ",", options: .backwards)?.lowerBound ?? line.endIndex
        let header = String(line[..<headerEnd])
        let nsHeader = header as NSString
        let matches = attributeRegex.matches(in: header, range: NSRange(location: 0, length: nsHeader.length))

        for match in matches where match.numberOfRanges == 3 {
            let key = nsHeader.substring(with: match.range(at: 1)).lowercased()
            let value = nsHeader.substring(with: match.range(at: 2))

            switch key {
            case "group-title":
                info.group = value
            case "tvg-logo":
                info.logo = URL(string: value)
            case "tvg-id":
                info.tvgID = value
            default:
                break
            }
        }

        return info
    }
}

private extension String {
    /// Boş değilse self, boşsa nil döner.
    var nonEmpty: String? {
        isEmpty ? nil : self
    }
}
