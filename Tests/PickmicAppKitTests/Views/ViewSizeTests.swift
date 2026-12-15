import AppKit
import SwiftUI
import Testing
import PickmicCore
import PickmicDesign
import PickmicL10n
@testable import PickmicAppKit

/// Measured sizes against the Figma "Telas" snapshot.
/// Figma nodes: Popover 31:272 (frame 01), 31:364 (frame 02), 31:447 (frame 03), all 320 x 312.
/// Window 31:524 is 560 x 570: a 52 pt title bar, a 516 pt Content node and a 1 pt border on each edge.
/// macOS draws the title bar and has no 1 pt border on the Settings window, so the content is 516 pt tall.
@MainActor
@Suite struct ViewSizeTests {
    static let figmaPopoverHeights: [String: CGFloat] = ["31:272": 312, "31:364": 312, "31:447": 312]
    static let figmaPopoverWidth: CGFloat = 320
    static let figmaSettingsWindowWidth: CGFloat = 560
    /// 516 before the language row, plus the new first row of "Geral": 56 pt row + 1 pt divider
    /// (Figma "3 - Idiomas", "List group" 227 = 4 * 56 + 3 * 1).
    static let figmaSettingsContentHeight: CGFloat = 516 + 56 + 1

    private func makeModel(
        connected: [AudioDevice], defaultUID: String, automatic: Bool = true
    ) -> AppModel {
        let provider = AppFakeProvider(devices: connected, defaultUID: defaultUID)
        let settings = AppFakeSettings(
            priorityUIDs: ["builtin"], automaticEnabled: automatic, knownDeviceNames: AppFixture.names
        )
        let model = AppModel(
            provider: provider, settings: settings, notifier: AppFakeNotifier(), loginItem: AppFakeLoginItem()
        )
        model.reload()
        return model
    }

    private func fittingSize<V: View>(of view: V) -> CGSize {
        let host = NSHostingView(rootView: view)
        host.layoutSubtreeIfNeeded()
        return host.fittingSize
    }

    private func popoverSize(_ model: AppModel) -> CGSize {
        fittingSize(of: MenuPopoverView(model: model, openSettings: {}, openSoundSettings: {}, quit: {}))
    }

    @Test func figmaPopoverNodesAgreeWithEachOther() {
        #expect(Set(Self.figmaPopoverHeights.values).count == 1)
    }

    @Test func popoverMatchesFigmaInFrameOne() {
        let size = popoverSize(makeModel(connected: [AppFixture.builtIn], defaultUID: "builtin"))
        #expect(size.width == Self.figmaPopoverWidth)
        #expect(size.height == Self.figmaPopoverHeights["31:272"])
    }

    @Test func popoverMatchesFigmaInFrameTwo() {
        let model = makeModel(connected: [AppFixture.builtIn, AppFixture.airpods], defaultUID: "builtin")
        let size = popoverSize(model)
        #expect(size.width == Self.figmaPopoverWidth)
        #expect(size.height == Self.figmaPopoverHeights["31:364"])
    }

    @Test func popoverMatchesFigmaInFrameThree() {
        let model = makeModel(
            connected: [AppFixture.builtIn, AppFixture.airpods], defaultUID: "airpods", automatic: false
        )
        let size = popoverSize(model)
        #expect(size.width == Self.figmaPopoverWidth)
        #expect(size.height == Self.figmaPopoverHeights["31:447"])
    }

    @Test func popoverHasZeroLayoutShiftBetweenStates() {
        let one = popoverSize(makeModel(connected: [AppFixture.builtIn], defaultUID: "builtin"))
        let two = popoverSize(makeModel(connected: [AppFixture.builtIn, AppFixture.airpods], defaultUID: "builtin"))
        let three = popoverSize(makeModel(
            connected: [AppFixture.builtIn, AppFixture.airpods], defaultUID: "airpods", automatic: false
        ))
        #expect(one == two)
        #expect(two == three)
    }

    @Test func settingsMatchesFigmaWindowContent() {
        let model = makeModel(connected: [AppFixture.builtIn, AppFixture.airpods], defaultUID: "builtin")
        let size = fittingSize(of: SettingsView(model: model))
        #expect(size.width == Self.figmaSettingsWindowWidth)
        #expect(size.height == Self.figmaSettingsContentHeight)
        #expect(size.width - 2 * PK.Space.s6 == PK.Size.settingsContentWidth)
    }

    /// The "Atualizações" section adds a 24 pt gap, a 40 pt section title, a 24 pt gap and a list group
    /// of 2 * 56 + 1 = 113 pt. Figma frame "12 · Ajustes · atualizações": window 570 -> 771 (+201).
    static let figmaUpdatesSectionHeight: CGFloat = 24 + 40 + 24 + 113

    private func makeModelWithUpdater(lastCheck: Date? = nil) -> AppModel {
        let model = AppModel(
            provider: AppFakeProvider(devices: [AppFixture.builtIn, AppFixture.airpods], defaultUID: "builtin"),
            settings: AppFakeSettings(priorityUIDs: ["builtin"], knownDeviceNames: AppFixture.names),
            notifier: AppFakeNotifier(), loginItem: AppFakeLoginItem(),
            updater: AppFakeUpdater(lastCheck: lastCheck), appVersion: "0.1.0"
        )
        model.reload()
        return model
    }

    @Test func updatesSectionGrowsTheWindowByTheFigmaDifference() {
        #expect(Self.figmaUpdatesSectionHeight == 201)
        let size = fittingSize(of: SettingsView(model: makeModelWithUpdater()))
        #expect(size.width == Self.figmaSettingsWindowWidth)
        #expect(size.height == Self.figmaSettingsContentHeight + Self.figmaUpdatesSectionHeight)
    }

    @Test(arguments: L10n.supportedLanguages)
    func updatesSectionSizeDoesNotDependOnTheTextLanguage(_ language: String) {
        let model = makeModelWithUpdater(lastCheck: Date())
        let size = L10n.withLanguage(language) { fittingSize(of: SettingsView(model: model)) }
        #expect(size.height == Self.figmaSettingsContentHeight + Self.figmaUpdatesSectionHeight, "\(language)")
    }

    @Test func settingsHeightDoesNotDependOnConnections() {
        let a = fittingSize(of: SettingsView(
            model: makeModel(connected: [AppFixture.builtIn], defaultUID: "builtin")
        ))
        let b = fittingSize(of: SettingsView(
            model: makeModel(connected: [AppFixture.builtIn, AppFixture.airpods, AppFixture.webcam], defaultUID: "builtin")
        ))
        #expect(a == b)
    }

    @Test(arguments: ["pt-BR", "ru", "zh-Hans", "en"])
    func settingsSizeDoesNotDependOnTheTextLanguage(_ language: String) {
        // The language is forced for this task only, so parallel tests keep their own language.
        let model = makeModel(connected: [AppFixture.builtIn, AppFixture.airpods], defaultUID: "builtin")
        let reference = L10n.withLanguage("pt-BR") { fittingSize(of: SettingsView(model: model)) }
        let size = L10n.withLanguage(language) { fittingSize(of: SettingsView(model: model)) }
        #expect(size == reference)
        #expect(size.height == Self.figmaSettingsContentHeight)
    }

    @Test func popoverSizeDoesNotDependOnTheTextLanguage() {
        let model = makeModel(connected: [AppFixture.builtIn, AppFixture.airpods], defaultUID: "builtin")
        let reference = L10n.withLanguage("pt-BR") { popoverSize(model) }
        for language in ["ru", "zh-Hans", "en", "id"] {
            #expect(L10n.withLanguage(language) { popoverSize(model) } == reference, "\(language)")
        }
    }

    @Test(arguments: ["pt-BR", "ru", "zh-Hans"])
    func languageRowKeepsItsBoxesInEveryLanguage(_ language: String) {
        let size = L10n.withLanguage(language) {
            fittingSize(of: PopUpPickerRow(
                title: L10n.string(.languageTitle), detail: L10n.string(.languageDetail),
                automaticTitle: L10n.string(.languageAutomatic),
                options: L10n.languageChoices.map { .init(id: $0.id, title: $0.nativeName) },
                selection: .constant(nil)
            ).frame(width: PK.Size.settingsContentWidth))
        }
        #expect(size == CGSize(width: PK.Size.settingsContentWidth, height: PK.Size.settingRowHeight))
    }

    @Test func logoIsTheFigmaSize() {
        let size = fittingSize(of: PickmicLogo().frame(width: PK.Size.appIconInRow, height: PK.Size.appIconInRow))
        #expect(size == CGSize(width: PK.Size.appIconInRow, height: PK.Size.appIconInRow))
    }
}
