import Foundation
import Testing
import PickmicCore
import PickmicL10n
@testable import PickmicAppKit

/// The manual language choice. These tests change the process-wide language override, so they run one after
/// another and every test puts the override back to automatic when it ends.
@MainActor
@Suite("AppModel language", .serialized) struct AppModelLanguageTests {
    private func makeModel(
        settings: AppFakeSettings = AppFakeSettings(priorityUIDs: ["builtin"], knownDeviceNames: AppFixture.names)
    ) -> (AppModel, AppFakeSettings) {
        let provider = AppFakeProvider(devices: [AppFixture.builtIn, AppFixture.airpods], defaultUID: "builtin")
        let model = AppModel(
            provider: provider, settings: settings, notifier: AppFakeNotifier(), loginItem: AppFakeLoginItem()
        )
        model.reload()
        return (model, settings)
    }

    /// A language that is not the one of the Mac, so a change is always visible.
    private var otherLanguage: String { L10n.supportedLanguages.first { $0 != L10n.macLanguage }! }

    @Test func startsInAutomaticMode() {
        L10n.setOverride(nil)
        let (model, settings) = makeModel()
        #expect(model.language == nil)
        #expect(settings.languageOverride == nil)
        #expect(model.languageRevision == 0)
    }

    @Test func setLanguageSavesAppliesAndBumpsTheRevision() {
        defer { L10n.setOverride(nil) }
        L10n.setOverride(nil)
        let (model, settings) = makeModel()
        let before = model.languageRevision
        model.setLanguage(otherLanguage)
        #expect(model.language == otherLanguage)
        #expect(settings.languageOverride == otherLanguage)
        #expect(L10n.currentLanguage == otherLanguage)
        #expect(model.languageRevision == before + 1)
    }

    @Test func setLanguageRebuildsTheDeviceSubtitlesInTheNewLanguage() throws {
        defer { L10n.setOverride(nil) }
        let (model, _) = makeModel()
        // "builtin" is in use (automatic mode, another device ignored); "airpods" is connected and ignored.
        model.setLanguage("en")
        #expect(model.devices.first { $0.id == "builtin" }?.subtitle == L10n.string(.subtitleInUseBest, language: "en"))
        #expect(model.devices.first { $0.id == "airpods" }?.subtitle == L10n.string(.subtitleIgnored, language: "en"))
        #expect(model.priorityItems.first?.subtitle == L10n.string(.subtitleBuiltIn, language: "en"))
        model.setLanguage("pt-BR")
        #expect(model.devices.first { $0.id == "builtin" }?.subtitle == L10n.string(.subtitleInUseBest, language: "pt-BR"))
        #expect(model.devices.first { $0.id == "airpods" }?.subtitle == L10n.string(.subtitleIgnored, language: "pt-BR"))
        #expect(model.priorityItems.first?.subtitle == L10n.string(.subtitleBuiltIn, language: "pt-BR"))
        // The two languages really differ for these texts, so the checks above prove something.
        for key in [L10n.Key.subtitleInUseBest, .subtitleIgnored, .subtitleBuiltIn] {
            #expect(L10n.string(key, language: "en") != L10n.string(key, language: "pt-BR"))
        }
    }

    @Test func setLanguageNilRestoresAutomatic() {
        defer { L10n.setOverride(nil) }
        let (model, settings) = makeModel()
        model.setLanguage(otherLanguage)
        let revision = model.languageRevision
        model.setLanguage(nil)
        #expect(model.language == nil)
        #expect(settings.languageOverride == nil)
        #expect(L10n.currentLanguage == L10n.macLanguage)
        #expect(model.languageRevision == revision + 1)
    }

    @Test func theSavedLanguageIsAppliedAtInit() {
        defer { L10n.setOverride(nil) }
        L10n.setOverride(nil)
        let (model, _) = makeModel(settings: AppFakeSettings(
            priorityUIDs: ["builtin"], knownDeviceNames: AppFixture.names, languageOverride: otherLanguage
        ))
        #expect(model.language == otherLanguage)
        #expect(L10n.currentLanguage == otherLanguage)
    }

    @Test func aSavedUnknownLanguageIsIgnoredAtInit() {
        defer { L10n.setOverride(nil) }
        L10n.setOverride(nil)
        let (model, _) = makeModel(settings: AppFakeSettings(languageOverride: "xx"))
        #expect(model.language == nil)
        #expect(L10n.currentLanguage == L10n.macLanguage)
    }

    @Test func settingAnUnknownLanguageFallsBackToAutomatic() {
        defer { L10n.setOverride(nil) }
        let (model, settings) = makeModel()
        model.setLanguage("xx")
        #expect(model.language == nil)
        #expect(settings.languageOverride == nil)
    }

    @Test func theNextNotificationUsesTheNewLanguage() {
        defer { L10n.setOverride(nil) }
        let (model, _) = makeModel()
        model.setLanguage("en")
        #expect(L10n.string(.notificationSwitchedTitle) == L10n.string(.notificationSwitchedTitle, language: "en"))
    }
}
