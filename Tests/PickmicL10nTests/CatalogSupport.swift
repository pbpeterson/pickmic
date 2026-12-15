import Foundation
@testable import PickmicL10n

// Test-only data about each text. The app never reads it, so it lives here and not in `Sources/`.

extension L10n.Key {
    /// Largest allowed width, in display units (see `L10n.displayWidth`). Every box in the Figma design
    /// has a fixed size and one line, so a longer text would be cut with "…".
    var maxWidth: Int {
        switch self {
        case .automaticTitle: 22
        case .automaticHintOn, .automaticHintOff: 34
        case .sectionMicrophone: 36
        case .menuSettings, .menuSound, .menuQuit: 30
        case .subtitleBuiltIn, .subtitleBluetooth, .subtitleUSB, .subtitleOther,
             .subtitleInUseBest, .subtitleInUseSystem, .subtitleIgnored, .subtitleDisconnected: 34
        case .badgeConnected, .badgeDisconnected: 16
        case .priorityTitle, .generalTitle, .updatesTitle: 40
        case .priorityDetail: 90
        case .generalDetail: 80
        case .updatesDetail: 80
        case .loginTitle, .notifyTitle, .restoreTitle, .updatesAutoTitle: 44
        case .loginDetail, .notifyDetail, .restoreDetail, .updatesAutoDetail: 66
        case .updatesVersion: 30
        case .updatesLastCheck: 50
        case .updatesNever: 36
        case .updatesCheckNow: 20
        case .languageTitle: 30
        case .languageDetail: 46
        case .languageAutomatic: 16
        case .notificationKeptTitle, .notificationSwitchedTitle: 40
        case .notificationKeptBody, .notificationSwitchedBody, .notificationDisconnectedBody,
             .notificationConnectedBody: 100
        case .accessibilitySelected: 60
        case .accessibilityOn, .accessibilityOff: 20
        }
    }

    /// The real box a text is drawn in, from the Figma layout: width in points, the font, and how many
    /// lines fit. `nil` for texts that are not drawn (accessibility). Tests measure the text with the real font.
    var box: L10n.Box? {
        switch self {
        case .automaticTitle: L10n.Box(width: 190, fontSize: 13, weight: .semibold)
        case .automaticHintOn, .automaticHintOff: L10n.Box(width: 190, fontSize: 11, weight: .regular)
        case .sectionMicrophone: L10n.Box(width: 280, fontSize: 13, weight: .semibold)
        case .menuSettings, .menuQuit: L10n.Box(width: 240, fontSize: 13, weight: .regular)   // a shortcut sits on the right
        case .menuSound: L10n.Box(width: 280, fontSize: 13, weight: .regular)
        case .subtitleBuiltIn, .subtitleBluetooth, .subtitleUSB, .subtitleOther,
             .subtitleInUseBest, .subtitleInUseSystem, .subtitleIgnored, .subtitleDisconnected:
            L10n.Box(width: 204, fontSize: 11, weight: .regular)
        case .badgeConnected, .badgeDisconnected: L10n.Box(width: 110, fontSize: 11, weight: .medium)
        case .priorityTitle, .generalTitle, .updatesTitle: L10n.Box(width: 512, fontSize: 15, weight: .semibold)
        case .priorityDetail, .generalDetail, .updatesDetail: L10n.Box(width: 512, fontSize: 12, weight: .regular)
        case .loginTitle, .notifyTitle, .restoreTitle, .updatesAutoTitle: L10n.Box(width: 426, fontSize: 13, weight: .regular)
        case .loginDetail, .notifyDetail, .restoreDetail, .updatesAutoDetail: L10n.Box(width: 426, fontSize: 12, weight: .regular)
        // Figma "Update row": the text column is 512 - 2 * 16 padding - 16 gap - 170 (largest button) = 294 wide.
        case .updatesVersion: L10n.Box(width: 294, fontSize: 13, weight: .regular)
        // The date is longest in a text such as "Last checked: yesterday, 12:50 PM"; the test fills %1$@ with a device name.
        case .updatesLastCheck, .updatesNever: L10n.Box(width: 294, fontSize: 12, weight: .regular)
        // Figma "Button" / Label: the button is at most 170 wide (16 padding on each side), Label/L.
        case .updatesCheckNow: L10n.Box(width: 138, fontSize: 13, weight: .medium)
        // Figma "Language row": the text column is 294 wide (510 - 2 * 16 padding - 16 gap - 168 pop-up).
        case .languageTitle: L10n.Box(width: 294, fontSize: 13, weight: .regular)
        case .languageDetail: L10n.Box(width: 294, fontSize: 12, weight: .regular)
        // Figma "Pop-up button" / Label: 122 wide, Label/L.
        case .languageAutomatic: L10n.Box(width: 122, fontSize: 13, weight: .medium)
        case .notificationKeptTitle, .notificationSwitchedTitle: L10n.Box(width: 288, fontSize: 13, weight: .semibold)
        case .notificationKeptBody, .notificationSwitchedBody, .notificationDisconnectedBody,
             .notificationConnectedBody: L10n.Box(width: 288, fontSize: 12, weight: .regular, lines: 2)
        case .accessibilitySelected, .accessibilityOn, .accessibilityOff: nil
        }
    }

    /// Context for the translator: where the text appears and what the placeholders are.
    var translatorNote: String {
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
        case .updatesTitle: "Heading of the settings section about app updates."
        case .updatesDetail: "Help text under that heading. The app uses the internet only to look for new versions."
        case .updatesAutoTitle: "Setting name: the app looks for new versions by itself. A switch sits on the right of it."
        case .updatesAutoDetail: "Help text of that setting: it checks once a day, and the user chooses when to install."
        case .updatesVersion: "Shows the version of the app. %1$@ = version number such as 0.1.0. Keep the placeholder."
        case .updatesLastCheck: "Under the version: when the app last looked for updates. %1$@ = a short date and time such as 'today, 12:50'. Keep the placeholder."
        case .updatesNever: "Under the version: the app did not look for updates yet. Replaces the whole 'last check' line."
        case .updatesCheckNow: "Button label: look for a new version now. Short: the button is at most 170 pt wide, one line."
        case .languageAutomatic: "Value of the language pop-up when the app follows the language of the Mac. It is also the first item of the language menu. Short: it sits in a 122 pt label."
        case .notificationKeptTitle: "Notification title: a new device connected but the app kept the current microphone."
        case .notificationKeptBody: "Notification body. %1$@ = name of the new device that was ignored, %2$@ = name of the microphone that stays. Keep both placeholders; you may reorder them."
        case .notificationSwitchedTitle: "Notification title: the app changed the microphone."
        case .notificationSwitchedBody: "Notification body. %1$@ = name of the microphone now in use. Keep the placeholder."
        case .notificationDisconnectedBody: "Notification body: the microphone in use was disconnected. %1$@ = name of the disconnected device, %2$@ = name of the microphone now in use. Keep both placeholders; you may reorder them."
        case .notificationConnectedBody: "Notification body: a device connected and macOS made it the input. %1$@ = name of that device. Keep the placeholder."
        case .accessibilitySelected: "VoiceOver value of the selected microphone. %1$@ = its subtitle (for example 'In use')."
        case .accessibilityOn: "VoiceOver value of a switch that is on."
        case .accessibilityOff: "VoiceOver value of a switch that is off."
        }
    }
}

extension L10n {
    /// Size of the place where a text is drawn.
    struct Box: Equatable {
        enum Weight { case regular, medium, semibold }
        let width: Double
        let fontSize: Double
        let weight: Weight
        let lines: Int
        init(width: Double, fontSize: Double, weight: Weight, lines: Int = 1) {
            self.width = width; self.fontSize = fontSize; self.weight = weight; self.lines = lines
        }
    }

    /// Width of `text` in display units: 1 per normal letter, 2 per full-width (CJK) character, 0 per combining mark.
    static func displayWidth(_ text: String) -> Int {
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
