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
        // Notifications
        case notificationKeptTitle = "notification.kept.title"
        case notificationKeptBody = "notification.kept.body"
        case notificationSwitchedTitle = "notification.switched.title"
        case notificationSwitchedBody = "notification.switched.body"
        // Accessibility (read by VoiceOver, not drawn)
        case accessibilitySelected = "accessibility.selected"
        case accessibilityOn = "accessibility.on"
        case accessibilityOff = "accessibility.off"

        /// Largest allowed width, in display units (see `L10n.displayWidth`). Every box in the Figma design
        /// has a fixed size and one line, so a longer text would be cut with "…".
        public var maxWidth: Int {
            switch self {
            case .automaticTitle: 22
            case .automaticHintOn, .automaticHintOff: 34
            case .sectionMicrophone: 36
            case .menuSettings, .menuSound, .menuQuit: 30
            case .subtitleBuiltIn, .subtitleBluetooth, .subtitleUSB, .subtitleOther,
                 .subtitleInUseBest, .subtitleInUseSystem, .subtitleIgnored, .subtitleDisconnected: 34
            case .badgeConnected, .badgeDisconnected: 16
            case .priorityTitle, .generalTitle: 40
            case .priorityDetail: 90
            case .generalDetail: 80
            case .loginTitle, .notifyTitle, .restoreTitle: 44
            case .loginDetail, .notifyDetail, .restoreDetail: 66
            case .languageTitle: 30
            case .languageDetail: 46
            case .languageAutomatic: 16
            case .notificationKeptTitle, .notificationSwitchedTitle: 40
            case .notificationKeptBody, .notificationSwitchedBody: 100
            case .accessibilitySelected: 60
            case .accessibilityOn, .accessibilityOff: 20
            }
        }

        /// The real box a text is drawn in, from the Figma layout: width in points, the font, and how many
        /// lines fit. `nil` for texts that are not drawn (accessibility). Tests measure the text with the real font.
        public var box: Box? {
            switch self {
            case .automaticTitle: Box(width: 190, fontSize: 13, weight: .semibold)
            case .automaticHintOn, .automaticHintOff: Box(width: 190, fontSize: 11, weight: .regular)
            case .sectionMicrophone: Box(width: 280, fontSize: 13, weight: .semibold)
            case .menuSettings, .menuQuit: Box(width: 240, fontSize: 13, weight: .regular)   // a shortcut sits on the right
            case .menuSound: Box(width: 280, fontSize: 13, weight: .regular)
            case .subtitleBuiltIn, .subtitleBluetooth, .subtitleUSB, .subtitleOther,
                 .subtitleInUseBest, .subtitleInUseSystem, .subtitleIgnored, .subtitleDisconnected:
                Box(width: 204, fontSize: 11, weight: .regular)
            case .badgeConnected, .badgeDisconnected: Box(width: 110, fontSize: 11, weight: .medium)
            case .priorityTitle, .generalTitle: Box(width: 512, fontSize: 15, weight: .semibold)
            case .priorityDetail, .generalDetail: Box(width: 512, fontSize: 12, weight: .regular)
            case .loginTitle, .notifyTitle, .restoreTitle: Box(width: 426, fontSize: 13, weight: .regular)
            case .loginDetail, .notifyDetail, .restoreDetail: Box(width: 426, fontSize: 12, weight: .regular)
            // Figma "Language row": the text column is 294 wide (510 - 2 * 16 padding - 16 gap - 168 pop-up).
            case .languageTitle: Box(width: 294, fontSize: 13, weight: .regular)
            case .languageDetail: Box(width: 294, fontSize: 12, weight: .regular)
            // Figma "Pop-up button" / Label: 122 wide, Label/L.
            case .languageAutomatic: Box(width: 122, fontSize: 13, weight: .medium)
            case .notificationKeptTitle, .notificationSwitchedTitle: Box(width: 288, fontSize: 13, weight: .semibold)
            case .notificationKeptBody, .notificationSwitchedBody: Box(width: 288, fontSize: 12, weight: .regular, lines: 2)
            case .accessibilitySelected, .accessibilityOn, .accessibilityOff: nil
            }
        }

        /// Context for the translator: where the text appears and what the placeholders are.
        public var translatorNote: String {
            switch self {
            case .automaticTitle: "Title of the main switch in the menu bar popover. Automatic microphone choice."
            case .automaticHintOn: "Small line under the switch when automatic mode is ON. It says the app avoids bad microphones (such as AirPods)."
            case .automaticHintOff: "Small line under the switch when automatic mode is OFF. macOS picks the microphone."
            case .sectionMicrophone: "Section header above the list of microphones."
            case .menuSettings: "Menu item. Opens the app settings window. Keep the ellipsis. Product name Pickmic stays."
            case .menuSound: "Menu item. Opens the macOS Sound settings. Use Apple's own name for macOS Sound Settings."
            case .menuQuit: "Menu item. Quits the app. Product name Pickmic stays."
            case .subtitleBuiltIn: "Under a device name: the microphone built into the Mac."
            case .subtitleBluetooth: "Under a device name: a Bluetooth device. Usually stays 'Bluetooth'."
            case .subtitleUSB: "Under a device name: a USB device. Usually stays 'USB'."
            case .subtitleOther: "Under a device name: a generic microphone of unknown type."
            case .subtitleInUseBest: "Under the device that is the current input, when the app is ignoring another connected device because its quality is worse."
            case .subtitleInUseSystem: "Under the device that is the current input, when automatic mode is off and macOS chose it."
            case .subtitleIgnored: "Under a device that is connected but ignored by the app (a lower priority)."
            case .subtitleDisconnected: "Under a device that is not connected now."
            case .badgeConnected: "Small green label: the device is connected."
            case .badgeDisconnected: "Small gray label: the device is not connected."
            case .priorityTitle: "Heading of the settings section with the draggable list of microphones."
            case .priorityDetail: "Help text under that heading. The list order is the priority; the user can drag rows."
            case .generalTitle: "Heading of the general settings section."
            case .generalDetail: "Help text under the general heading."
            case .loginTitle: "Setting name: start the app when the user logs in to the Mac."
            case .loginDetail: "Help text of that setting."
            case .notifyTitle: "Setting name: show a notification when the app switches or ignores a microphone."
            case .notifyDetail: "Help text of that setting."
            case .restoreTitle: "Setting name: when automatic mode is turned off, give the choice back to macOS."
            case .restoreDetail: "Help text of that setting."
            case .languageTitle: "Setting name: the language of the app. A pop-up button sits on the right of it."
            case .languageDetail: "Help text of that setting. The default choice is 'Automatic', which follows the language of the Mac."
            case .languageAutomatic: "Value of the language pop-up when the app follows the language of the Mac. It is also the first item of the language menu. Short: it sits in a 122 pt label."
            case .notificationKeptTitle: "Notification title: a new device connected but the app kept the current microphone."
            case .notificationKeptBody: "Notification body. %1$@ = name of the new device that was ignored, %2$@ = name of the microphone that stays. Keep both placeholders; you may reorder them."
            case .notificationSwitchedTitle: "Notification title: the app changed the microphone."
            case .notificationSwitchedBody: "Notification body. %1$@ = name of the microphone now in use. Keep the placeholder."
            case .accessibilitySelected: "VoiceOver value of the selected microphone. %1$@ = its subtitle (for example 'In use')."
            case .accessibilityOn: "VoiceOver value of a switch that is on."
            case .accessibilityOff: "VoiceOver value of a switch that is off."
            }
        }
    }

    /// Size of the place where a text is drawn.
    public struct Box: Sendable, Equatable {
        public enum Weight: Sendable { case regular, medium, semibold }
        public let width: Double
        public let fontSize: Double
        public let weight: Weight
        public let lines: Int
        public init(width: Double, fontSize: Double, weight: Weight, lines: Int = 1) {
            self.width = width; self.fontSize = fontSize; self.weight = weight; self.lines = lines
        }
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
        guard let path = bundle.path(forResource: language, ofType: "lproj") else { return nil }
        return Bundle(path: path)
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

    // MARK: Width

    /// Width of `text` in display units: 1 per normal letter, 2 per full-width (CJK) character, 0 per combining mark.
    public static func displayWidth(_ text: String) -> Int {
        text.unicodeScalars.reduce(0) { total, scalar in
            switch scalar.properties.generalCategory {
            case .nonspacingMark, .enclosingMark, .format: return total
            default: break
            }
            switch scalar.value {
            case 0x1100...0x115F, 0x2E80...0xA4CF, 0xAC00...0xD7A3, 0xF900...0xFAFF,
                 0xFE30...0xFE6F, 0xFF00...0xFF60, 0xFFE0...0xFFE6:
                return total + 2
            default:
                return total + 1
            }
        }
    }
}
