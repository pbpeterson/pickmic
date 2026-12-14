import AppKit
import SwiftUI

/// The Figma settings window has a 52 pt title bar and the content starts right below it.
/// macOS draws a shorter title bar, so the content needs extra space on top to sit at the same
/// distance from the top edge of the window as in the design.
enum TitleBarInset {
    /// Height of the "Window title bar" component in Figma.
    static let figmaTitleBarHeight: CGFloat = 52

    /// Extra space above the content. Zero while the native height is unknown.
    static func top(nativeTitleBar: CGFloat?) -> CGFloat {
        guard let nativeTitleBar else { return 0 }
        return max(0, figmaTitleBarHeight - nativeTitleBar)
    }
}

/// Reports the height of the title bar of the window that holds this view.
struct TitleBarHeightReader: NSViewRepresentable {
    let onChange: @MainActor (CGFloat) -> Void

    func makeNSView(context: Context) -> NSView { Probe(onChange: onChange) }
    func updateNSView(_ nsView: NSView, context: Context) {}

    final class Probe: NSView {
        private let onChange: @MainActor (CGFloat) -> Void

        init(onChange: @escaping @MainActor (CGFloat) -> Void) {
            self.onChange = onChange
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            // Frame minus the content layout area is the title bar (and toolbar, if any).
            let height = window.frame.height - window.contentLayoutRect.height
            let onChange = onChange
            Task { @MainActor in onChange(height) }
        }
    }
}
