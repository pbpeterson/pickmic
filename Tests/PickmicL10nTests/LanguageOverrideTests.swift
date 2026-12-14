import AppKit
import Foundation
import Testing
@testable import PickmicL10n

/// Tests that read or write the process-wide override. They run one after another, and each one
/// puts the override back to automatic when it ends.
@Suite("Language override (process-wide)", .serialized) struct GlobalLanguageOverrideTests {
    /// The language the Mac asks for, found without the override in play.
    private var macLanguage: String { L10n.macLanguage }

    @Test func automaticFollowsTheMacLanguage() {
        L10n.setOverride(nil)
        #expect(L10n.currentLanguage == macLanguage)
        #expect(L10n.overrideLanguage == nil)
    }

    @Test func overrideBeatsTheMacLanguage() {
        defer { L10n.setOverride(nil) }
        let other = L10n.supportedLanguages.first { $0 != macLanguage }!
        L10n.setOverride(other)
        #expect(L10n.currentLanguage == other)
        #expect(L10n.string(.menuQuit) == L10n.string(.menuQuit, language: other))
    }

    @Test func nilGoesBackToAutomatic() {
        defer { L10n.setOverride(nil) }
        let other = L10n.supportedLanguages.first { $0 != macLanguage }!
        L10n.setOverride(other)
        L10n.setOverride(nil)
        #expect(L10n.currentLanguage == macLanguage)
        #expect(L10n.overrideLanguage == nil)
    }

    @Test func anUnknownIdIsIgnoredAndFallsBackToAutomatic() {
        defer { L10n.setOverride(nil) }
        L10n.setOverride("xx")
        #expect(L10n.currentLanguage == macLanguage)
        #expect(L10n.overrideLanguage == nil)
        // A known override is also dropped when an unknown id arrives after it.
        L10n.setOverride("en")
        L10n.setOverride("klingon")
        #expect(L10n.overrideLanguage == nil)
    }

    @Test(arguments: L10n.supportedLanguages)
    func everySupportedLanguageCanBeSetAndReturnsItsOwnText(_ language: String) {
        defer { L10n.setOverride(nil) }
        L10n.setOverride(language)
        #expect(L10n.currentLanguage == language)
        for key in L10n.Key.allCases {
            #expect(L10n.string(key) == L10n.string(key, language: language), "\(language) \(key.rawValue)")
        }
    }

    @Test func theTaskLocalLanguageBeatsTheGlobalOverride() {
        defer { L10n.setOverride(nil) }
        L10n.setOverride("ru")
        L10n.withLanguage("en") {
            #expect(L10n.currentLanguage == "en")
            #expect(L10n.string(.menuQuit) == L10n.string(.menuQuit, language: "en"))
        }
        // Outside the block the global override is back.
        #expect(L10n.currentLanguage == "ru")
    }
}

/// Tests that never touch the process-wide state: they use the task-local language only.
@Suite("Language override (task-local)") struct TaskLocalLanguageTests {
    @Test(arguments: L10n.supportedLanguages)
    func everySupportedLanguageCanBeForced(_ language: String) {
        L10n.withLanguage(language) {
            #expect(L10n.currentLanguage == language)
            for key in L10n.Key.allCases {
                #expect(L10n.string(key) == L10n.string(key, language: language), "\(language) \(key.rawValue)")
            }
        }
    }

    @Test func forcedLanguagesReturnDifferentTexts() {
        let pt = L10n.withLanguage("pt-BR") { L10n.string(.languageAutomatic) }
        let en = L10n.withLanguage("en") { L10n.string(.languageAutomatic) }
        #expect(pt == "Automático")
        #expect(en == "Automatic")
    }

    @Test func nestedBlocksUseTheInnerLanguage() {
        L10n.withLanguage("fr") {
            L10n.withLanguage("es") { #expect(L10n.currentLanguage == "es") }
            #expect(L10n.currentLanguage == "fr")
        }
    }

    @Test func anUnknownTaskLocalIdIsIgnored() {
        let expected = L10n.currentLanguage
        L10n.withLanguage("xx") { #expect(L10n.currentLanguage == expected) }
    }

    @Test func theTaskLocalLanguageStaysInsideChildTasks() async {
        await L10n.withLanguage("id") {
            await Task { #expect(L10n.currentLanguage == "id") }.value
        }
    }
}

/// The 7 native names the pop-up shows. They are never translated and are not in the catalog.
@Suite("Language choices") struct LanguageChoiceTests {
    @Test func theChoicesFollowTheFigmaMenuOrder() {
        #expect(L10n.languageChoices.map(\.id) == ["pt-BR", "en", "zh-Hans", "es", "fr", "ru", "id"])
        #expect(L10n.languageChoices.map(\.id) == L10n.supportedLanguages)
        #expect(L10n.languageChoices.map(\.nativeName) == [
            "Português (Brasil)", "English", "中文（简体）", "Español", "Français", "Русский", "Bahasa Indonesia",
        ])
    }

    /// The pop-up label is one line, 122 pt wide (Figma "Pop-up button" / Label), 13 pt medium.
    @Test(arguments: L10n.supportedLanguages)
    func theNativeNameFitsThePopUpLabelWithoutCutting(_ id: String) throws {
        let choice = try #require(L10n.languageChoices.first { $0.id == id })
        let font = NSFont.systemFont(ofSize: 13, weight: .medium)
        let width = (choice.nativeName as NSString).size(withAttributes: [.font: font]).width
        #expect(width <= 122, "\(choice.nativeName): \(width) pt in a 122 pt label")
    }
}
