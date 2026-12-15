import Foundation
import Synchronization

/// Every user-visible text of Pickmic. The source language is Portuguese (Brazil): `pt-BR.lproj`.
/// Add a language by adding `Resources/<id>.lproj/Localizable.strings` with ALL keys below.
public enum L10n {
    /// The languages the app ships. `pt-BR` is the source language. Folder names follow Apple language identifiers.
    /// Arabic, Bengali and Hindi (also among the 10 most spoken, Ethnologue 2025) are postponed until a native
    /// human review exists. A Mac set to one of them uses English.
    public static let supportedLanguages = ["pt-BR", "en", "zh-Hans", "es", "fr", "ru", "id"]

    /// One language the user can pick by hand. The name is written in that language and is never translated,
    /// so it is not in the catalog.
    public struct LanguageChoice: Sendable, Equatable, Identifiable {
        public let id: String
        public let nativeName: String
    }

    /// The choices of the language pop-up in Settings, in menu order. Same ids as `supportedLanguages`.
    public static let languageChoices: [LanguageChoice] = [
        LanguageChoice(id: "pt-BR", nativeName: "Português (Brasil)"),
        LanguageChoice(id: "en", nativeName: "English"),
        LanguageChoice(id: "zh-Hans", nativeName: "中文（简体）"),
        LanguageChoice(id: "es", nativeName: "Español"),
        LanguageChoice(id: "fr", nativeName: "Français"),
        LanguageChoice(id: "ru", nativeName: "Русский"),
        LanguageChoice(id: "id", nativeName: "Bahasa Indonesia"),
    ]

    /// Name of the SwiftPM resource bundle that holds the `.lproj` folders.
    static let resourceBundleName = "Pickmic_PickmicL10n.bundle"

    /// One text of the app. `rawValue` is the key in `Localizable.strings`.
    public enum Key: String, CaseIterable, Sendable {
        // Popover
        case automaticTitle = "popover.automatic.title"
        case automaticHintOn = "popover.automatic.hint.on"
        case automaticHintOff = "popover.automatic.hint.off"
        case sectionMicrophone = "popover.section.microphone"
        case menuSettings = "popover.item.settings"
        case menuSound = "popover.item.sound"
        case menuQuit = "popover.item.quit"
        // Device subtitles
        case subtitleBuiltIn = "device.subtitle.builtin"
        case subtitleBluetooth = "device.subtitle.bluetooth"
        case subtitleUSB = "device.subtitle.usb"
        case subtitleOther = "device.subtitle.other"
        case subtitleInUseBest = "device.subtitle.inuse.best"
        case subtitleInUseSystem = "device.subtitle.inuse.system"
        case subtitleIgnored = "device.subtitle.ignored"
        case subtitleDisconnected = "device.subtitle.disconnected"
        // Badges
        case badgeConnected = "badge.connected"
        case badgeDisconnected = "badge.disconnected"
        // Settings window
        case priorityTitle = "settings.priority.title"
        case priorityDetail = "settings.priority.detail"
        case generalTitle = "settings.general.title"
        case generalDetail = "settings.general.detail"
        case loginTitle = "settings.login.title"
        case loginDetail = "settings.login.detail"
        case notifyTitle = "settings.notify.title"
        case notifyDetail = "settings.notify.detail"
        case restoreTitle = "settings.restore.title"
        case restoreDetail = "settings.restore.detail"
        case languageTitle = "settings.language.title"
        case languageDetail = "settings.language.detail"
        case languageAutomatic = "language.automatic"
        case updatesTitle = "settings.updates.title"
        case updatesDetail = "settings.updates.detail"
        case updatesAutoTitle = "settings.updates.auto.title"
        case updatesAutoDetail = "settings.updates.auto.detail"
        case updatesVersion = "settings.updates.version"
        case updatesLastCheck = "settings.updates.lastCheck"
        case updatesNever = "settings.updates.never"
        case updatesCheckNow = "settings.updates.checkNow"
        // Notifications
        case notificationKeptTitle = "notification.kept.title"
        case notificationKeptBody = "notification.kept.body"
        case notificationSwitchedTitle = "notification.switched.title"
        case notificationSwitchedBody = "notification.switched.body"
        case notificationDisconnectedBody = "notification.disconnected.body"
        case notificationConnectedBody = "notification.connected.body"
        // Accessibility (read by VoiceOver, not drawn)
        case accessibilitySelected = "accessibility.selected"
        case accessibilityOn = "accessibility.on"
        case accessibilityOff = "accessibility.off"
    }

    // MARK: Lookup

    /// The language of the Mac as the app sees it: the first language of the Mac that the app has, else English.
    public static let macLanguage: String = resolveLanguage(
        preferred: Locale.preferredLanguages,
        available: supportedLanguages.filter { bundle(for: $0) != nil }
    )

    /// The language the user picked by hand, shared by the whole process. `nil` means automatic.
    private static let manualLanguage = Mutex<String?>(nil)

    /// A language forced for one task and its child tasks. Tests use it to read texts in a fixed language
    /// without touching the process-wide choice.
    @TaskLocal private static var taskLanguage: String?

    /// The language the user picked by hand, or `nil` when the app follows the Mac.
    public static var overrideLanguage: String? { manualLanguage.withLock { $0 } }

    /// Sets the language picked by hand. `nil` goes back to automatic (the language of the Mac).
    /// An id the app does not ship is ignored and counts as automatic. Applies at once, with no restart.
    public static func setOverride(_ language: String?) {
        let valid = language.flatMap { supportedLanguages.contains($0) ? $0 : nil }
        manualLanguage.withLock { $0 = valid }
    }

    /// The language the app uses now. Priority: the language forced for this task, then the language
    /// picked by hand, then the language of the Mac.
    public static var currentLanguage: String {
        taskLanguage ?? overrideLanguage ?? macLanguage
    }

    /// Runs `operation` with `language` forced for the current task. It wins over every other choice.
    /// An unknown id is ignored: the operation runs with the current language.
    public static func withLanguage<R>(_ language: String, _ operation: () throws -> R) rethrows -> R {
        guard supportedLanguages.contains(language) else { return try operation() }
        return try $taskLanguage.withValue(language, operation: operation)
    }

    /// Async version of `withLanguage(_:_:)`. Child tasks keep the forced language.
    public nonisolated(nonsending) static func withLanguage<R>(
        _ language: String,
        _ operation: nonisolated(nonsending) () async throws -> R
    ) async rethrows -> R {
        guard supportedLanguages.contains(language) else { return try await operation() }
        return try await $taskLanguage.withValue(language, operation: operation)
    }

    /// The localized text for `key` in the language of the Mac. Falls back to English, then to Portuguese,
    /// so a key never shows its raw name.
    public static func string(_ key: Key) -> String {
        string(key, language: currentLanguage)
            ?? string(key, language: "en")
            ?? string(key, language: "pt-BR")
            ?? key.rawValue
    }

    /// Picks the language to use. The first language of the Mac that matches an available one wins;
    /// with no match the answer is English (or the first available language when English is missing).
    /// `preferred` are identifiers such as `pt-PT` or `zh-Hant-TW`.
    public static func resolveLanguage(preferred: [String], available: [String]) -> String {
        for identifier in preferred {
            if let match = bestMatch(for: identifier, in: available) { return match }
        }
        if available.contains("en") { return "en" }
        return available.first ?? "en"
    }

    private static func bestMatch(for identifier: String, in available: [String]) -> String? {
        if available.contains(identifier) { return identifier }
        let wanted = Locale.Language(identifier: identifier)
        guard let code = wanted.languageCode?.identifier else { return nil }
        // "zh-TW" and "zh-HK" carry no script but mean Traditional Chinese.
        let wantedScript = wanted.script?.identifier
            ?? (["TW", "HK", "MO"].contains(wanted.region?.identifier ?? "") ? "Hant" : nil)
        return available.first { candidate in
            let option = Locale.Language(identifier: candidate)
            guard option.languageCode?.identifier == code else { return false }
            // Scripts must agree when both are known (Simplified Chinese is not Traditional Chinese).
            if let optionScript = option.script?.identifier, let wantedScript { return optionScript == wantedScript }
            return true
        }
    }

    /// The text for `key` with positional arguments (`%1$@`, `%2$@`).
    public static func format(_ key: Key, _ arguments: CVarArg...) -> String {
        String(format: string(key), locale: Locale.current, arguments: arguments)
    }

    /// The text for `key` in a fixed language. Used by tests and previews. `nil` when the language has no folder.
    public static func string(_ key: Key, language: String) -> String? {
        guard let languageBundle = bundle(for: language) else { return nil }
        let marker = "\u{0}missing"
        let value = languageBundle.localizedString(forKey: key.rawValue, value: marker, table: nil)
        return value == marker ? nil : value
    }

    /// The `.lproj` bundle of one language, or `nil`.
    public static func bundle(for language: String) -> Bundle? {
        languageBundle(for: language, in: bundle)
    }

    /// The `.lproj` folder of `language` inside `resources`, found without regard to case.
    /// SwiftPM 6.3 writes the folder names in lowercase (`pt-br.lproj`); SwiftPM 6.4 keeps `pt-BR.lproj`.
    static func languageBundle(for language: String, in resources: Bundle) -> Bundle? {
        if let path = resources.path(forResource: language, ofType: "lproj") { return Bundle(path: path) }
        guard let root = resources.resourcePath,
              let folders = try? FileManager.default.contentsOfDirectory(atPath: root),
              let folder = folders.first(where: { $0.lowercased() == language.lowercased() + ".lproj" })
        else { return nil }
        return Bundle(path: (root as NSString).appendingPathComponent(folder))
    }

    // MARK: Bundle location

    /// The resource bundle. In the packaged app it sits in `Contents/Resources`; in tests and `swift run`
    /// SwiftPM's own accessor finds it.
    public static let bundle: Bundle = locateBundle(resourceURL: Bundle.main.resourceURL, fallback: { Bundle.module })

    /// Looks for the resource bundle inside `resourceURL`; uses `fallback` when it is not there.
    static func locateBundle(resourceURL: URL?, fallback: () -> Bundle) -> Bundle {
        if let url = resourceURL?.appendingPathComponent(resourceBundleName), let found = Bundle(url: url) {
            return found
        }
        return fallback()
    }
}
