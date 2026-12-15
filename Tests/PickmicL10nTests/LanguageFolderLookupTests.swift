import Foundation
import Testing
@testable import PickmicL10n

/// SwiftPM 6.3 writes the language folders in lowercase: `pt-br.lproj`, `zh-hans.lproj`. SwiftPM 6.4 keeps
/// `pt-BR.lproj`. The app must find both. Regression: on Swift 6.3 the Portuguese and Chinese texts were
/// not found, and the app showed English.
@Suite("Language folder lookup") struct LanguageFolderLookupTests {
    /// A resource bundle in a temporary folder with the given `.lproj` folder names.
    private func makeBundle(folders: [String]) throws -> (bundle: Bundle, root: URL) {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("pickmic-lproj-\(UUID().uuidString)")
        for folder in folders {
            let lproj = root.appendingPathComponent(folder)
            try FileManager.default.createDirectory(at: lproj, withIntermediateDirectories: true)
            try "\"k\" = \"v\";\n".write(
                to: lproj.appendingPathComponent("Localizable.strings"), atomically: true, encoding: .utf8)
        }
        return (try #require(Bundle(path: root.path)), root)
    }

    @Test(arguments: [
        ("pt-BR", "pt-br.lproj"), ("zh-Hans", "zh-hans.lproj"),   // Swift 6.3 (lowercase)
        ("pt-BR", "pt-BR.lproj"), ("zh-Hans", "zh-Hans.lproj"),   // Swift 6.4 (as written)
        ("en", "en.lproj"),
    ])
    func findsTheFolderWhateverTheCase(language: String, folder: String) throws {
        let (resources, root) = try makeBundle(folders: [folder])
        defer { try? FileManager.default.removeItem(at: root) }
        let found = try #require(L10n.languageBundle(for: language, in: resources), "\(language) not found in \(folder)")
        #expect(found.localizedString(forKey: "k", value: nil, table: nil) == "v")
    }

    @Test func returnsNilForALanguageWithoutAFolder() throws {
        let (resources, root) = try makeBundle(folders: ["en.lproj"])
        defer { try? FileManager.default.removeItem(at: root) }
        #expect(L10n.languageBundle(for: "pt-BR", in: resources) == nil)
    }

    @Test func everyShippedLanguageIsFoundInTheRealBundle() {
        for language in L10n.supportedLanguages {
            #expect(L10n.bundle(for: language) != nil, "\(language) has no folder in the app bundle")
        }
    }
}
