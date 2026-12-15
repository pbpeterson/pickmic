import Foundation
import Testing
import PickmicCore
import PickmicL10n
@testable import PickmicAppKit

/// The "Atualizações" section: what the model shows and does through the `Updating` seam.
@MainActor
@Suite("AppModel updates") struct AppModelUpdatesTests {
    private func makeModel(updater: (any Updating)?, version: String = "0.1.0") -> AppModel {
        AppModel(
            provider: AppFakeProvider(devices: [AppFixture.builtIn], defaultUID: "builtin"),
            settings: AppFakeSettings(priorityUIDs: ["builtin"], knownDeviceNames: AppFixture.names),
            notifier: AppFakeNotifier(), loginItem: AppFakeLoginItem(),
            updater: updater, appVersion: version
        )
    }

    @Test func sectionIsHiddenWithoutAnUpdater() {
        #expect(makeModel(updater: nil).showsUpdates == false)
    }

    @Test func sectionShowsWithAnUpdater() {
        #expect(makeModel(updater: AppFakeUpdater()).showsUpdates)
    }

    @Test func switchStartsWithTheUpdaterValue() {
        #expect(makeModel(updater: AppFakeUpdater(automatic: false)).automaticallyChecksForUpdates == false)
        #expect(makeModel(updater: AppFakeUpdater(automatic: true)).automaticallyChecksForUpdates)
    }

    @Test func switchWritesThroughToTheUpdater() {
        let updater = AppFakeUpdater(automatic: true)
        let model = makeModel(updater: updater)
        model.automaticallyChecksForUpdates = false
        #expect(updater.automaticallyChecksForUpdates == false)
        #expect(model.automaticallyChecksForUpdates == false)
        model.automaticallyChecksForUpdates = true
        #expect(updater.automaticallyChecksForUpdates)
    }

    @Test func checkNowCallsTheUpdaterOnce() {
        let updater = AppFakeUpdater()
        let model = makeModel(updater: updater)
        model.checkForUpdates()
        #expect(updater.checkCount == 1)
    }

    @Test func checkNowDoesNothingWhenTheUpdaterIsBusy() {
        let updater = AppFakeUpdater(canCheck: false)
        let model = makeModel(updater: updater)
        model.checkForUpdates()
        #expect(updater.checkCount == 0)
    }

    @Test func checkNowDoesNothingWithoutAnUpdater() {
        makeModel(updater: nil).checkForUpdates()
    }

    @Test func buttonIsDisabledWhileTheUpdaterIsBusy() {
        #expect(makeModel(updater: AppFakeUpdater(canCheck: false)).canCheckForUpdates == false)
        #expect(makeModel(updater: AppFakeUpdater(canCheck: true)).canCheckForUpdates)
    }

    @Test func versionTextUsesTheInjectedVersion() {
        let model = makeModel(updater: AppFakeUpdater(), version: "1.2.3")
        #expect(L10n.withLanguage("pt-BR") { model.versionText } == "Versão 1.2.3")
        #expect(L10n.withLanguage("en") { model.versionText } == "Version 1.2.3")
    }

    @Test func lastCheckTextWithoutACheck() {
        let model = makeModel(updater: AppFakeUpdater(lastCheck: nil))
        #expect(L10n.withLanguage("pt-BR") { model.lastCheckText } == L10n.string(.updatesNever, language: "pt-BR"))
    }

    @Test func lastCheckTextForTodayIsRelative() {
        let model = makeModel(updater: AppFakeUpdater(lastCheck: Date()))
        let text = L10n.withLanguage("pt-BR") { model.lastCheckText }
        #expect(text.hasPrefix("Última busca: "))
        #expect(text.hasPrefix("Última busca: hoje"))
    }

    @Test func lastCheckTextUsesTheAppLanguageNotTheMacLanguage() {
        let model = makeModel(updater: AppFakeUpdater(lastCheck: Date()))
        let text = L10n.withLanguage("en") { model.lastCheckText }
        #expect(text.hasPrefix("Last checked: "))
        #expect(text.hasPrefix("Last checked: today"))
    }

    @Test func refreshReadsTheUpdaterAgain() {
        let updater = AppFakeUpdater(automatic: true, lastCheck: nil, canCheck: true)
        let model = makeModel(updater: updater)
        updater.lastUpdateCheckDate = Date()
        updater.canCheckForUpdates = false
        updater.automaticallyChecksForUpdates = false
        model.refreshUpdates()
        #expect(model.lastUpdateCheck != nil)
        #expect(model.canCheckForUpdates == false)
        #expect(model.automaticallyChecksForUpdates == false)
    }

    @Test func checkNowRefreshesTheState() {
        let updater = AppFakeUpdater(canCheck: true)
        let model = makeModel(updater: updater)
        model.checkForUpdates()
        #expect(model.canCheckForUpdates == false)
    }
}
