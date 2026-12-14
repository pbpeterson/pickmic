import Testing
@testable import PickmicL10n

private let all = L10n.supportedLanguages

/// The app uses the first language of the Mac that it has. No match: English.
@Suite("Language resolver") struct ResolverTests {
    @Test(arguments: [
        (["en-US"], "en"),
        (["en-GB"], "en"),
        (["pt-BR"], "pt-BR"),
        (["pt-PT"], "pt-BR"),            // same language: Brazilian Portuguese is the closest text we have
        (["es-MX"], "es"),
        (["fr-CA"], "fr"),
        (["ru-RU"], "ru"),
        (["id-ID"], "id"),
        (["hi-IN"], "en"),               // Hindi, Bengali and Arabic are postponed: English
        (["bn-BD"], "en"),
        (["ar-SA"], "en"),
        (["ar-SA", "fr-FR"], "fr"),      // a later language of the Mac can still match
        (["zh-Hans-CN"], "zh-Hans"),
        (["zh-CN"], "zh-Hans"),
        (["zh-Hans"], "zh-Hans"),
        (["zh-Hant-TW"], "en"),          // Traditional Chinese is not translated: English
        (["zh-TW"], "en"),
        (["zh-HK"], "en"),
        (["de-DE"], "en"),               // no German: English
        (["he-IL"], "en"),
        (["ja-JP"], "en"),
        ([], "en"),
        (["de-DE", "es-MX"], "es"),      // second language of the Mac matches
        (["de-DE", "en-US", "fr-FR"], "en"),
        (["en-GB", "pt-BR"], "en"),      // the first language wins
        (["zh-Hant-TW", "fr-FR"], "fr"),
    ] as [([String], String)])
    func theMacLanguageWinsAndEnglishIsTheFallback(_ preferred: [String], _ expected: String) {
        #expect(L10n.resolveLanguage(preferred: preferred, available: all) == expected)
    }

    @Test func languagesWithoutAFolderAreSkipped() {
        // Only Portuguese and English exist yet: Spanish Mac -> English.
        #expect(L10n.resolveLanguage(preferred: ["es-ES"], available: ["pt-BR", "en"]) == "en")
        // Only Portuguese exists: everything falls to the one language we have.
        #expect(L10n.resolveLanguage(preferred: ["fr-FR"], available: ["pt-BR"]) == "pt-BR")
        #expect(L10n.resolveLanguage(preferred: ["en-US"], available: []) == "en")
    }

    @Test func theLookupFallsBackFromTheMacLanguageToEnglishToPortuguese() {
        // Whatever the Mac language is, a key never shows its raw name.
        for key in L10n.Key.allCases {
            #expect(L10n.string(key) != key.rawValue, "\(key.rawValue) has no text")
        }
    }
}
