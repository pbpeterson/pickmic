import Foundation
import Testing
import PickmicCore

@Suite("UserDefaultsSettingsStore")
struct UserDefaultsSettingsStoreTests {
    private func makeDefaults() -> (UserDefaults, String) {
        let suite = "pickmic.tests.\(UUID().uuidString)"
        return (UserDefaults(suiteName: suite)!, suite)
    }

    @Test func defaults() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = UserDefaultsSettingsStore(defaults: defaults)
        #expect(store.priorityUIDs == [])
        #expect(store.automaticEnabled == true)
        #expect(store.notifyOnSwitch == true)
        #expect(store.restoreSystemDefaultOnDisable == false)
        #expect(store.openAtLogin == false)
        #expect(store.knownDeviceNames == [:])
        #expect(store.languageOverride == nil)
    }

    @Test func languageOverridePersistsAcrossInstances() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        UserDefaultsSettingsStore(defaults: defaults).languageOverride = "ru"
        #expect(UserDefaultsSettingsStore(defaults: defaults).languageOverride == "ru")
        #expect(defaults.string(forKey: "pickmic.language") == "ru")
    }

    @Test func settingTheLanguageOverrideToNilRemovesTheKey() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = UserDefaultsSettingsStore(defaults: defaults)
        store.languageOverride = "en"
        store.languageOverride = nil
        #expect(store.languageOverride == nil)
        #expect(defaults.object(forKey: "pickmic.language") == nil)
    }

    @Test func valuesPersistAcrossInstances() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = UserDefaultsSettingsStore(defaults: defaults)
        store.priorityUIDs = ["b", "a"]
        store.automaticEnabled = false
        store.notifyOnSwitch = false
        store.restoreSystemDefaultOnDisable = true
        store.openAtLogin = true
        store.knownDeviceNames = ["a": "Alpha"]

        let other = UserDefaultsSettingsStore(defaults: defaults)
        #expect(other.priorityUIDs == ["b", "a"])
        #expect(other.automaticEnabled == false)
        #expect(other.notifyOnSwitch == false)
        #expect(other.restoreSystemDefaultOnDisable == true)
        #expect(other.openAtLogin == true)
        #expect(other.knownDeviceNames == ["a": "Alpha"])
    }

    @Test func keysUsePickmicPrefix() {
        let (defaults, suite) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = UserDefaultsSettingsStore(defaults: defaults)
        store.priorityUIDs = ["a"]
        store.automaticEnabled = false
        store.notifyOnSwitch = false
        store.restoreSystemDefaultOnDisable = true
        store.openAtLogin = true
        store.knownDeviceNames = ["a": "Alpha"]

        let keys = Set(defaults.persistentDomain(forName: suite)?.keys.map { $0 } ?? [])
        #expect(keys.count == 6)
        #expect(keys.allSatisfy { $0.hasPrefix("pickmic.") })
    }
}
