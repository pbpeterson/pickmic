import AppKit
import SwiftUI
import Testing
@testable import PickmicDesign

// Numbers come from the Figma component "Button", Variant=Secondary: height 28, padding 0/16,
// radius 999, Label/L text. Fills: Default bg/subtle, Hover bg/hover, Pressed border/strong, Disabled bg/disabled.

@MainActor
private func fittingSize<V: View>(_ view: V, width: CGFloat? = nil) -> CGSize {
    let host = NSHostingView(rootView: width.map { AnyView(view.frame(width: $0)) } ?? AnyView(view))
    host.layoutSubtreeIfNeeded()
    return host.fittingSize
}

@MainActor
@Suite("Button")
struct PickmicButtonTests {
    @Test("Figma token numbers")
    func tokens() {
        #expect(PK.Size.buttonHeight == 28)
        #expect(PK.Space.s4 == 16)
        #expect(PK.Radius.full == 999)
    }

    @Test("The fills follow the Figma variants")
    func fills() {
        #expect(PickmicButton.Visual.normal.fill == PK.Colors.bgSubtle)
        #expect(PickmicButton.Visual.hover.fill == PK.Colors.bgHover)
        #expect(PickmicButton.Visual.pressed.fill == PK.Colors.borderStrong)
        #expect(PickmicButton.Visual.disabled.fill == PK.Colors.bgDisabled)
        #expect(PickmicButton.Visual.normal.textColor == PK.Colors.textPrimary)
        #expect(PickmicButton.Visual.hover.textColor == PK.Colors.textPrimary)
        #expect(PickmicButton.Visual.pressed.textColor == PK.Colors.textPrimary)
        #expect(PickmicButton.Visual.disabled.textColor == PK.Colors.textDisabled)
    }

    @Test("The visual follows the state")
    func visualForState() {
        #expect(PickmicButton.Visual.make(isEnabled: true, isHovering: false, isPressed: false) == .normal)
        #expect(PickmicButton.Visual.make(isEnabled: true, isHovering: true, isPressed: false) == .hover)
        #expect(PickmicButton.Visual.make(isEnabled: true, isHovering: true, isPressed: true) == .pressed)
        #expect(PickmicButton.Visual.make(isEnabled: false, isHovering: true, isPressed: true) == .disabled)
    }

    @Test("The button is 28 high in every state", arguments: PickmicButton.Visual.allCases)
    func heightInEveryState(_ visual: PickmicButton.Visual) {
        #expect(fittingSize(PickmicButton.Face("Buscar agora", visual: visual)).height == 28)
    }

    @Test("The width is the text plus 16 points on each side")
    func widthFollowsTheText() {
        let text = Text("Buscar agora").font(PK.Text.labelL.font)
        let textWidth = fittingSize(text).width
        let width = fittingSize(PickmicButton.Face("Buscar agora", visual: .normal)).width
        #expect(abs(width - (textWidth + 32)) < 0.5)
    }

    @Test("The label never wraps")
    func oneLine() {
        let size = fittingSize(PickmicButton.Face(String(repeating: "Buscar agora ", count: 10), visual: .normal))
        #expect(size.height == 28)
    }

    @Test("A button row is 512 x 56 with a long detail")
    func rowSize() {
        let row = SettingButtonRow(
            title: "Versão 0.1.0", detail: String(repeating: "Última busca ", count: 12),
            buttonTitle: "Buscar agora", isEnabled: true, action: {}
        )
        #expect(fittingSize(row, width: 512) == CGSize(width: 512, height: 56))
    }
}
