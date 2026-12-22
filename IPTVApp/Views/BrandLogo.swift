import AppKit
import SwiftUI


struct BrandLogo: View {
    var body: some View {
        if let image = Self.image {
            Image(nsImage: image)
                .resizable()
                .scaledToFit()
        } else {
            Image(systemName: "tv")
                .resizable()
                .scaledToFit()
                .foregroundStyle(.secondary)
        }
    }

    private static let image: NSImage? = {
        guard let url = Bundle.main.url(forResource: "logo", withExtension: "png") else { return nil }
        return NSImage(contentsOf: url)
    }()
}
