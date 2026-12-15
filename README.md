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
- It uses the network only to check for updates. See Updates.
- It has no Dock icon. It is a menu bar app only.

## Permissions

Pickmic needs very little from macOS.

| Permission | When | Required? |
| --- | --- | --- |
| Open Anyway (Privacy & Security) | The first time you open a downloaded copy. The app is not notarized. | Yes, once. It asks for an administrator password or Touch ID. |
| Notifications | At first launch. Pickmic asks to show alerts. | No. If you refuse, Pickmic still switches the microphone. It does not tell you. |
| Login Items | Only when you turn on **Open at Login**. macOS can show a notice. | No. |
| Network | Only to check for updates. Pickmic asks on the second launch. | No. You can turn it off in Settings. |

Pickmic does not need these:

- **Microphone access.** The code never reads audio. It reads the device list and sets the default input.
- **Accessibility or Full Disk Access.** The code does not use them.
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
| Check for Updates Automatically | Let Pickmic look for a new version on its own. |
| Check Now | Look for a new version right now. |

## Updates

Pickmic updates itself. It uses [Sparkle](https://sparkle-project.org). It reads one file from GitHub to see if a new version exists.

- On the second launch, Pickmic asks if it may check for updates automatically. You can say no.
- It sends no personal data. Pickmic does not add anything of its own.
- To turn it off, clear **Check for Updates Automatically** in Settings.
- To check by hand, click **Check Now** in Settings.
- Each update has a signature. Pickmic installs it only if the signature is valid.

Version 0.1.0 has no updater. If you have it, download the next version by hand once. After that, updates are automatic.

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

## Release

A release needs a signing key for Sparkle. Do this setup once:

1. Download the Sparkle tools from the [Sparkle releases](https://github.com/sparkle-project/Sparkle/releases). Use the same version as in `Package.resolved`.
2. Run `bin/generate_keys`. It saves the private key in your login Keychain. It prints the public key.
3. Put the public key in `Resources/Info.plist` as `SUPublicEDKey`.
4. Run `bin/generate_keys -x sparkle_private_key`. It writes the private key to a file.
5. Copy the content of that file into the repository secret `SPARKLE_ED_PRIVATE_KEY`. Then delete the file.
6. Keep a safe backup of the key. If you lose it, old versions cannot trust new updates.

Then, for each release:

1. Set `CFBundleShortVersionString` in `Resources/Info.plist`. Raise `CFBundleVersion` too.
2. Push a tag, for example `v0.2.0`. It must match the version.

The workflow tests the app and builds the dmg and zip. It signs the zip and makes `appcast.xml`. It uploads all three files to the GitHub release. If the secret is missing, the workflow stops.

## License

Pickmic is free software under the [MIT License](LICENSE).
