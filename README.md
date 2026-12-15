# Pickmic

Pickmic keeps your best microphone as the Mac input. It lives in the menu bar.

**Before:** you connect AirPods. macOS makes them the input. Your good microphone stops.
**After:** Pickmic sees the change. It sets your chosen microphone back. It tells you.
You never open Sound settings.

## Install

You need a Mac with macOS 26 or later. Pickmic runs on Apple Silicon and on Intel.

### Option 1: download the app (no Swift needed)

1. Download the `.dmg` file from the [latest release](https://github.com/pbpeterson/pickmic/releases/latest). A `.zip` is also there.
2. Open the disk image. Drag `Pickmic.app` onto `Applications`.
3. Open `Pickmic` from `/Applications`. macOS says it cannot check the app. This is expected (see Limits).
4. Open **System Settings**, then **Privacy & Security**. Scroll down and click **Open Anyway**.

You do this once. You can also run `xattr -dr com.apple.quarantine /Applications/Pickmic.app` in Terminal.

### Option 2: build from source

You also need Swift 6.2 or later.

```sh
git clone https://github.com/pbpeterson/pickmic.git && cd pickmic
scripts/make-app.sh
open .build/app/Pickmic.app
```

The first build takes about 30 seconds. A microphone icon appears in the menu bar. Click it.

To keep Pickmic, copy `.build/app/Pickmic.app` to `/Applications`. Then turn on **Open at Login** in Settings.

## What Pickmic does

- **Picks the microphone for you.** Pickmic follows a priority list. The first connected microphone in the list is the input.
- **Starts with a good order.** Built-in first, then USB, then Bluetooth, then other. Equal types sort by name. You can change it.
- **Switches back when a device steals the input.** A new device can become the input. If a better one is connected, Pickmic sets the better one again.
- **Tells you.** It shows a notification when it switches, when it ignores a new device, when the microphone in use disconnects, and when a new microphone connects and becomes the input. You can turn this off.
- **Lets you choose by hand.** Click a microphone in the menu. With automatic mode on, it moves to the top of the list. With automatic mode off, it sets the input and leaves the list as it is.
- **Lets you reorder.** In Pickmic Settings, drag the microphones to change the priority. Devices you unplugged stay in the list.
- **Can step aside.** Turn automatic mode off and Pickmic never changes the input. You can ask it to give the choice back to macOS (the device that connected last).
- **Hides fake devices.** Aggregate and virtual devices are not in the list.
- **Speaks 7 languages.** Portuguese (Brazil), English, Chinese (Simplified), Spanish, French, Russian, Indonesian. Pickmic follows the language of your Mac. You can pick another one in Settings.

By default, automatic mode is on, notifications are on, **Open at Login** is off, and the choice is not given back to macOS.

## What Pickmic does not do

- It does not record audio. It only reads the list of devices and the default input.
- It has no network code.
- It has no Dock icon. It is a menu bar app only.

## Permissions

Pickmic needs very little from macOS.

| Permission | When | Required? |
| --- | --- | --- |
| Open Anyway (Privacy & Security) | The first time you open a downloaded copy. The app is not notarized. | Yes, once. It asks for an administrator password or Touch ID. |
| Notifications | At first launch. Pickmic asks to show alerts. | No. If you refuse, Pickmic still switches the microphone. It does not tell you. |
| Login Items | Only when you turn on **Open at Login**. macOS can show a notice. | No. |

Pickmic does not need these:

- **Microphone access.** The code never reads audio. It reads the device list and sets the default input.
- **Accessibility, Full Disk Access or network access.** The code does not use them.
- **An administrator password to switch the microphone.** The switch runs as a normal user.

## Settings

Open the menu bar icon, then **Pickmic Settings…**. The names below are the English ones.

| Setting | Meaning |
| --- | --- |
| Microphone Priority | Drag to set which microphone wins. |
| Open at Login | Start Pickmic when you log in. |
| Notify When Switching | Show a banner when Pickmic switches or ignores a device. |
| Restore Default When Off | When you turn automatic mode off, set the input macOS would choose. |
| Language | Follow the Mac, or pick one of the 7 languages. |

## Limits

- The app has an ad-hoc signature only. It is not notarized, because that needs a paid Apple Developer ID. A downloaded copy shows a warning once. A copy you build yourself does not.
- It works with input devices only (microphones).
- Arabic, Bengali and Hindi are not included yet. A Mac set to one of them uses English.
- Memory: about 15 MB when idle, measured on one Mac with `footprint`.

## Develop

```sh
scripts/test.sh
scripts/make-release.sh   # builds .build/release/Pickmic-<version>.dmg and .zip (Apple Silicon + Intel)
```

The script runs `swift test` with the right plugin path for the Command Line Tools. You can pass `swift test` flags, for example `scripts/test.sh --filter PickmicCoreTests`.

| Target | Role |
| --- | --- |
| `PickmicCore` | Models, CoreAudio, priority policy, switch engine, settings. No UI. |
| `PickmicL10n` | Every text and its translations. One `.lproj` folder per language. |
| `PickmicDesign` | Design tokens and SwiftUI components from Figma. |
| `PickmicAppKit` | View models, views and system services. |
| `PickmicApp` | The `@main` entry point. |

To add a language, add `Resources/<id>.lproj/Localizable.strings` with all keys in `PickmicL10n`.

## License

Pickmic is free software under the [MIT License](LICENSE).
