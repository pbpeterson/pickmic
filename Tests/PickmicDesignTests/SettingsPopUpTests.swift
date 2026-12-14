import AppKit
import SwiftUI
import Testing
import PickmicL10n
@testable import PickmicDesign

// Numbers come from the Figma snapshot "3 - Idiomas": component "Pop-up button" (168 x 28, radius 999,
// padding 0/12, gap 8, label 122 x 16 Label/L, chevron 14 x 14) and node "Language row" (56 high, padding 16, gap 16).

@MainActor
private func fittingSize<V: View>(_ view: V, width: CGFloat? = nil) -> CGSize {
    let host = NSHostingView(rootView: width.map { AnyView(view.frame(width: $0)) } ?? AnyView(view))
    host.layoutSubtreeIfNeeded()
    return host.fittingSize
}

private let nativeNames = L10n.languageChoices.map(\.nativeName)

@MainActor
@Suite("Pop-up button sizes")
struct PopUpButtonTests {
    @Test("Figma token numbers")
    func tokens() {
        #expect(PK.Size.popUpWidth == 168)
        #expect(PK.Size.popUpHeight == 28)
        #expect(PK.Size.popUpChevron == 14)
        #expect(PK.Radius.full == 999)
        #expect(PK.Text.labelL.size == 13)
        #expect(PK.Text.labelL.weight == .medium)
    }

    @Test("The box is exactly 168 x 28 in every state", arguments: PopUpButton.Visual.allCases)
    func boxInEveryState(_ visual: PopUpButton.Visual) {
        #expect(fittingSize(PopUpButton("Automático", visual: visual)) == CGSize(width: 168, height: 28))
    }

    @Test("The box never changes with long text or any language name", arguments: PopUpButton.Visual.allCases)
    func boxWithEveryLanguageName(_ visual: PopUpButton.Visual) {
        let longText = String(repeating: "Idioma muito longo ", count: 10)
        for text in nativeNames + [longText, "", "W"] {
            let size = fittingSize(PopUpButton(text, visual: visual))
            #expect(size == CGSize(width: 168, height: 28), "\(text)")
        }
    }

    @Test("The label never wraps: one line of 16 points")
    func labelIsOneLine() {
        // If the text wrapped, the box would still be 28 high; so measure the text view itself.
        let text = Text(String(repeating: "Idioma muito longo ", count: 10))
            .font(PK.Text.labelL.font).lineLimit(1)
        #expect(fittingSize(text, width: 122).height <= PK.Text.labelL.lineHeight + 1)
    }

    @Test("The fills follow the Figma variants")
    func fills() {
        #expect(PopUpButton.Visual.normal.fill == PK.Colors.bgSubtle)
        #expect(PopUpButton.Visual.hover.fill == PK.Colors.bgHover)
        #expect(PopUpButton.Visual.open.fill == PK.Colors.bgDisabled)
        #expect(PopUpButton.Visual.disabled.fill == PK.Colors.bgSubtle)
        #expect(PopUpButton.Visual.normal.textColor == PK.Colors.textPrimary)
        #expect(PopUpButton.Visual.disabled.textColor == PK.Colors.textDisabled)
        #expect(PopUpButton.Visual.normal.chevronColor == PK.Colors.iconMuted)
        #expect(PopUpButton.Visual.disabled.chevronColor == PK.Colors.textDisabled)
    }
}

@MainActor
@Suite("Pop-up picker row sizes")
struct PopUpPickerRowTests {
    private func row(selection: String?, title: String = "Idioma", detail: String = "Por padrão, usa o idioma do Mac.") -> some View {
        PopUpPickerRow(
            title: title, detail: detail, automaticTitle: "Automático",
            options: L10n.languageChoices.map { .init(id: $0.id, title: $0.nativeName) },
            selection: .constant(selection)
        )
    }

    @Test("The row is 512 x 56 with every selection", arguments: [nil] + L10n.supportedLanguages.map { Optional($0) })
    func rowSize(_ selection: String?) {
        #expect(fittingSize(row(selection: selection), width: 512) == CGSize(width: 512, height: 56))
    }

    @Test("The row stays 56 high with very long texts")
    func rowWithLongTexts() {
        let long = String(repeating: "Texto muito longo ", count: 12)
        #expect(fittingSize(row(selection: "en", title: long, detail: long), width: 512).height == 56)
    }

    @Test("The label is the automatic title or the native name of the choice")
    func valueLabel() {
        #expect(PopUpPickerRow.valueLabel(selection: nil, automaticTitle: "Automático", options: [.init(id: "en", title: "English")]) == "Automático")
        #expect(PopUpPickerRow.valueLabel(selection: "en", automaticTitle: "Automático", options: [.init(id: "en", title: "English")]) == "English")
        // An id that is not in the list shows the automatic title instead of a raw id.
        #expect(PopUpPickerRow.valueLabel(selection: "xx", automaticTitle: "Automático", options: [.init(id: "en", title: "English")]) == "Automático")
    }

    @Test("The row boxes are the same in every language of the texts", arguments: L10n.supportedLanguages)
    func rowBoxesDoNotDependOnTheLanguage(_ language: String) {
        L10n.withLanguage(language) {
            let size = fittingSize(PopUpPickerRow(
                title: L10n.string(.languageTitle), detail: L10n.string(.languageDetail),
                automaticTitle: L10n.string(.languageAutomatic),
                options: L10n.languageChoices.map { .init(id: $0.id, title: $0.nativeName) },
                selection: .constant(nil)
            ), width: 512)
            #expect(size == CGSize(width: 512, height: 56), "\(language)")
        }
    }
}
