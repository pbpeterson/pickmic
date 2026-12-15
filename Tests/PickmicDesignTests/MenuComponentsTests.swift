import AppKit
import SwiftUI
import Testing
import PickmicL10n
@testable import PickmicDesign

/// Measured sizes come from the Figma snapshot ("1 - Design System", components page).
/// Views are measured with `NSHostingView.fittingSize` at the proposed popover content width.
@MainActor
private func measure<V: View>(_ view: V, width: CGFloat = 304) -> CGSize {
    let host = NSHostingView(rootView: view.frame(width: width))
    return host.fittingSize
}

@MainActor
@Suite("Menu components")
struct MenuComponentsTests {
    // MARK: Token values against the snapshot

    @Test func tokensMatchFigma() {
        #expect(PK.Size.deviceRowHeight == 48)
        #expect(PK.Size.deviceCheckSlot == 20)
        #expect(PK.Size.deviceCheckIcon == 16)
        #expect(PK.Size.deviceIconCircle == 32)
        #expect(PK.Size.deviceIcon == 18)
        #expect(PK.Size.menuItemHeight == 28)
        #expect(PK.Size.dividerHeight == 1)
        #expect(PK.Size.badgeHeight == 20)
        #expect(PK.Text.bodyM.lineHeight == 16)
        #expect(PK.Text.bodyXS.lineHeight == 16)
        #expect(PK.Text.heading3.lineHeight == 16)
    }

    // MARK: DeviceRow

    @Test func deviceRowIsExactly304By48InEveryVariant() {
        for selected in [true, false] {
            for enabled in [true, false] {
                for hover in [true, false] {
                    let size = measure(DeviceRowContent(
                        title: "MacBook Air", subtitle: "Microfone integrado", symbol: "laptopcomputer",
                        isSelected: selected, isEnabled: enabled, isHovering: hover))
                    #expect(size == CGSize(width: 304, height: 48),
                            "selected=\(selected) enabled=\(enabled) hover=\(hover)")
                }
            }
        }
    }

    @Test func deviceRowPublicViewIs304By48() {
        let size = measure(DeviceRow(title: "MacBook Air", subtitle: "Microfone integrado",
                                     symbol: "laptopcomputer", isSelected: true))
        #expect(size == CGSize(width: 304, height: 48))
    }

    @Test func deviceRowLongTextDoesNotChangeSize() {
        let size = measure(DeviceRow(
            title: String(repeating: "Microfone muito longo ", count: 10),
            subtitle: String(repeating: "Subtitulo muito longo ", count: 10),
            symbol: "mic", isSelected: false))
        #expect(size == CGSize(width: 304, height: 48))
    }

    @Test func deviceRowLayoutConstantsMatchFigma() {
        #expect(DeviceRowContent.checkSlot == 20)
        #expect(DeviceRowContent.iconCircle == 32)
        #expect(DeviceRowContent.horizontalPadding == 12)
        #expect(DeviceRowContent.gap == 12)
        // Text column width in Figma: 304 - 2 * 12 - 20 - 32 - 2 * 12 = 204.
        let text = 304 - 2 * DeviceRowContent.horizontalPadding - DeviceRowContent.checkSlot
            - DeviceRowContent.iconCircle - 2 * DeviceRowContent.gap
        #expect(text == 204)
    }

    // MARK: SectionHeader

    @Test func sectionHeaderHeightIsOneLine() {
        // Figma "Section header" instance is 16 high (heading3 line height), not 28.
        let size = measure(SectionHeader(L10n.string(.sectionMicrophone)))
        #expect(size == CGSize(width: 304, height: 16))
    }

    // MARK: MenuItemRow

    @Test(arguments: [true, false])
    func menuItemRowIs28High(hover: Bool) {
        let withShortcut = measure(MenuItemRowContent(
            title: L10n.string(.menuSettings), shortcut: "⌘,", isHovering: hover))
        let withoutShortcut = measure(MenuItemRowContent(
            title: L10n.string(.menuSound), shortcut: nil, isHovering: hover))
        #expect(withShortcut == CGSize(width: 304, height: 28))
        #expect(withoutShortcut == CGSize(width: 304, height: 28))
    }

    @Test func menuItemRowPublicViewIs28High() {
        let size = measure(MenuItemRow(L10n.string(.menuQuit), shortcut: "⌘Q") {})
        #expect(size == CGSize(width: 304, height: 28))
    }

    @Test func shortcutLabelIsDrawnFromTheKeyThatIsBound() {
        #expect(MenuItemRow.label(for: KeyboardShortcut(",", modifiers: .command)) == "⌘,")
        #expect(MenuItemRow.label(for: KeyboardShortcut("q", modifiers: .command)) == "⌘Q")
        #expect(MenuItemRow.label(for: KeyboardShortcut("q", modifiers: [.command, .shift])) == "⇧⌘Q")
    }

    // MARK: SectionDivider

    @Test func dividerIsOnePointHigh() {
        #expect(measure(SectionDivider()) == CGSize(width: 304, height: 1))
    }

    // MARK: StatusBadge

    @Test(arguments: [StatusBadge.Style.neutral, .success, .brand])
    func badgeIs20High(style: StatusBadge.Style) {
        let host = NSHostingView(rootView: StatusBadge(L10n.string(.badgeConnected), style: style))
        #expect(host.fittingSize.height == 20)
        // Hug width: text width plus 2 * 8 padding, always wider than the padding alone.
        #expect(host.fittingSize.width > 16)
    }

    @Test func badgeHeightIsTheSameForAnyText() {
        let short = NSHostingView(rootView: StatusBadge("OK")).fittingSize
        let long = NSHostingView(rootView: StatusBadge(L10n.string(.badgeDisconnected))).fittingSize
        #expect(short.height == 20)
        #expect(long.height == 20)
        #expect(long.width > short.width)
    }

    // MARK: Localized accessibility text

    @Test func deviceRowAccessibilityValueUsesTheCatalog() {
        #expect(DeviceRowContent.accessibilityText(isSelected: true, subtitle: "Zzz")
            == L10n.format(.accessibilitySelected, "Zzz"))
        #expect(DeviceRowContent.accessibilityText(isSelected: true, subtitle: "Zzz").contains("Zzz"))
        #expect(DeviceRowContent.accessibilityText(isSelected: false, subtitle: "Zzz") == "Zzz")
    }

    // MARK: Glass

    @Test func glassKeepsContentSize() {
        let size = measure(Color.clear.frame(width: 304, height: 100).pickmicGlass())
        #expect(size == CGSize(width: 304, height: 100))
    }
}
