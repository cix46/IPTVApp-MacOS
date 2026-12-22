import AppKit
import SwiftUI

/// SwiftUI penceresinin altta yatan NSWindow nesnesini yakalar.
/// Tam ekran düğmesinin doğru pencereyi bulabilmesi için kullanılır.
struct WindowAccessor: NSViewRepresentable {
    let onResolve: (NSWindow) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            if let window = view.window {
                configure(window)
            }
        }
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        DispatchQueue.main.async {
            if let window = view.window {
                configure(window)
            }
        }
    }

    private func configure(_ window: NSWindow) {
        window.collectionBehavior.insert(.fullScreenPrimary)
        onResolve(window)
    }
}
