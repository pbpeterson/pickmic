import AppKit
import Foundation
import Testing
@testable import PickmicL10n

/// `%1$@`, `%2$@`, `%d`, `%@` ... in a text, as a sorted list.
private func placeholders(in text: String) -> [String] {
    let regex = try! NSRegularExpression(pattern: "%(\\d+\\$)?[@dsf]")
    let range = NSRange(text.startIndex..., in: text)
    return regex.matches(in: text, range: range).map { String(text[Range($0.range, in: text)!]) }.sorted()
}

/// The 10 languages the app promises. A language is "done" when its folder passes every test below.
@Suite("Catalog of translations") struct CatalogTests {
    @Test func theAppShipsTheSevenReviewedLanguages() {
        #expect(L10n.supportedLanguages.count == 7)
        #expect(Set(L10n.supportedLanguages).count == 7)
        #expect(L10n.supportedLanguages.first == "pt-BR")
        // Arabic, Bengali and Hindi are postponed until a native human review exists.
        #expect(Set(L10n.supportedLanguages).isDisjoint(with: ["ar", "bn", "hi"]))
    }

    @Test(arguments: L10n.supportedLanguages)
    func everyKeyExistsAndNoOtherKeyIsPresent(_ language: String) throws {
        let bundle = try #require(L10n.bundle(for: language), "missing folder \(language).lproj")
        let url = try #require(bundle.url(forResource: "Localizable", withExtension: "strings"), "missing Localizable.strings in \(language)")
        let table = try #require(NSDictionary(contentsOf: url) as? [String: String], "\(language): file is not a valid .strings file")
        let expected = Set(L10n.Key.allCases.map(\.rawValue))
        #expect(Set(table.keys).subtracting(expected).isEmpty, "\(language): unknown keys \(Set(table.keys).subtracting(expected))")
        #expect(expected.subtracting(table.keys).isEmpty, "\(language): missing keys \(expected.subtracting(table.keys))")
    }

    @Test(arguments: L10n.supportedLanguages)
    func noTextIsEmptyOrHasEdgeSpaces(_ language: String) {
        for key in L10n.Key.allCases {
            guard let text = L10n.string(key, language: language) else { continue }
            #expect(!text.isEmpty, "\(language) \(key.rawValue): empty")
            #expect(text == text.trimmingCharacters(in: .whitespacesAndNewlines), "\(language) \(key.rawValue): edge spaces")
            #expect(!text.contains("\n"), "\(language) \(key.rawValue): line break")
        }
    }

    @Test(arguments: L10n.supportedLanguages)
    func placeholdersMatchTheSourceLanguage(_ language: String) {
        for key in L10n.Key.allCases {
            guard let source = L10n.string(key, language: "pt-BR"), let text = L10n.string(key, language: language) else { continue }
            #expect(placeholders(in: text) == placeholders(in: source), "\(language) \(key.rawValue): placeholders differ")
        }
    }

    @Test(arguments: L10n.supportedLanguages)
    func everyTextFitsItsBox(_ language: String) {
        for key in L10n.Key.allCases {
            guard let text = L10n.string(key, language: language) else { continue }
            #expect(L10n.displayWidth(text) <= key.maxWidth, "\(language) \(key.rawValue): width \(L10n.displayWidth(text)) > \(key.maxWidth): \(text)")
        }
    }

    /// The width test above counts letters, but a Cyrillic letter is wider than a Latin one. This test draws the
    /// text with the real system font in the real box of the Figma layout and fails when it needs more lines
    /// than the box has (the app would cut it with "…").
    @Test(arguments: L10n.supportedLanguages)
    func everyTextFitsItsBoxWithTheRealFont(_ language: String) {
        for key in L10n.Key.allCases {
            guard let box = key.box, var text = L10n.string(key, language: language) else { continue }
            // Device names the user may have: use a long, realistic pair.
            text = text.replacingOccurrences(of: "%1$@", with: "AirPods de Pedro")
                .replacingOccurrences(of: "%2$@", with: "MacBook Air")
            let weight: NSFont.Weight = switch box.weight { case .regular: .regular; case .medium: .medium; case .semibold: .semibold }
            let font = NSFont.systemFont(ofSize: box.fontSize, weight: weight)
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineBreakMode = .byWordWrapping
            let bounds = (text as NSString).boundingRect(
                with: CGSize(width: box.width, height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: [.font: font, .paragraphStyle: paragraph]
            )
            let lineHeight = font.ascender - font.descender + font.leading
            let lines = Int((bounds.height / lineHeight).rounded())
            #expect(lines <= box.lines, "\(language) \(key.rawValue): needs \(lines) lines in a \(Int(box.width)) pt box (\(box.lines) allowed): \(text)")
        }
    }

    /// Words like "Bluetooth" and "USB" stay the same everywhere, so identical texts are allowed,
    /// but a translation that is mostly a copy of Portuguese is not a translation.
    @Test(arguments: L10n.supportedLanguages.dropFirst())
    func theTranslationIsNotACopyOfPortuguese(_ language: String) {
        let brandKeys: Set<L10n.Key> = [.subtitleBluetooth, .subtitleUSB]
        let keys = L10n.Key.allCases.filter { !brandKeys.contains($0) }
        let same = keys.filter { L10n.string($0, language: language) == L10n.string($0, language: "pt-BR") }
        #expect(Double(same.count) / Double(keys.count) <= 0.25, "\(language): too many texts equal Portuguese: \(same.map(\.rawValue))")
    }

    @Test(arguments: L10n.supportedLanguages)
    func theProductNameIsNeverTranslated(_ language: String) {
        for key in [L10n.Key.menuSettings, .menuQuit] {
            guard let text = L10n.string(key, language: language) else { continue }
            #expect(text.contains("Pickmic"), "\(language) \(key.rawValue): the name Pickmic must stay in Latin letters")
        }
    }

    @Test func formatFillsPositionalArguments() {
        let text = L10n.format(.notificationDisconnectedBody, "AirPods", "MacBook")
        #expect(text.contains("AirPods") && text.contains("MacBook"))
    }

    @Test func missingLanguageReturnsNil() {
        #expect(L10n.string(.menuQuit, language: "xx") == nil)
    }

    @Test func bundleLookupPrefersTheResourcesFolderOfTheApp() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("l10n-\(UUID().uuidString)")
        let resources = root.appendingPathComponent("Resources")
        let fake = resources.appendingPathComponent(L10n.resourceBundleName)
        try FileManager.default.createDirectory(at: fake, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let found = L10n.locateBundle(resourceURL: resources, fallback: { Bundle.main })
        #expect(found.bundleURL.lastPathComponent == L10n.resourceBundleName)

        let missing = L10n.locateBundle(resourceURL: root, fallback: { Bundle.main })
        #expect(missing.bundleURL == Bundle.main.bundleURL)
    }

    @Test func displayWidthCountsFullWidthCharactersTwice() {
        #expect(L10n.displayWidth("Mic") == 3)
        #expect(L10n.displayWidth("麦克风") == 6)
        #expect(L10n.displayWidth("é") == 1)
    }
}
