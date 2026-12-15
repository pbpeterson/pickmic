import Foundation
import PickmicL10n
import Testing

private func repoRoot(from file: String = #filePath) -> URL {
    var url = URL(fileURLWithPath: file)
    while url.path != "/" {
        url.deleteLastPathComponent()
        if FileManager.default.fileExists(atPath: url.appendingPathComponent("Package.swift").path) {
            return url
        }
    }
    fatalError("Package.swift not found above \(file)")
}

private func readPlist(_ url: URL) throws -> [String: Any] {
    let data = try Data(contentsOf: url)
    return try #require(
        try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
}

@Suite("BundlePackagingTests")
struct BundlePackagingTests {
    @Test func infoPlistHasExpectedKeys() throws {
        let plist = try readPlist(repoRoot().appendingPathComponent("Resources/Info.plist"))
        #expect(plist["CFBundleIdentifier"] as? String == "app.pickmic.Pickmic")
        #expect(plist["CFBundleName"] as? String == "Pickmic")
        #expect(plist["CFBundleDisplayName"] as? String == "Pickmic")
        #expect(plist["CFBundleExecutable"] as? String == "Pickmic")
        #expect(plist["CFBundlePackageType"] as? String == "APPL")
        // The version changes with each release, so only its form is checked.
        let version = try #require(plist["CFBundleShortVersionString"] as? String)
        #expect(version.wholeMatch(of: /\d+\.\d+\.\d+/) != nil, "not x.y.z: \(version)")
        let build = try #require(plist["CFBundleVersion"] as? String)
        #expect(Int(build).map { $0 >= 1 } == true, "not a positive integer: \(build)")
        // Sparkle needs both. Without the key, no update can be verified.
        #expect(plist["SUFeedURL"] as? String == "https://github.com/pbpeterson/pickmic/releases/latest/download/appcast.xml")
        #expect((plist["SUPublicEDKey"] as? String).flatMap { Data(base64Encoded: $0) }?.count == 32)
        #expect(plist["SUEnableAutomaticChecks"] == nil, "Sparkle must ask the user first")
        #expect(plist["LSMinimumSystemVersion"] as? String == "26.0")
        #expect(plist["LSUIElement"] as? Bool == true)
        #expect(plist["NSHumanReadableCopyright"] as? String == "Pickmic")
    }

    @Test func appIconIsAValidIcnsFileWithAllSizes() throws {
        let root = repoRoot()
        let plist = try readPlist(root.appendingPathComponent("Resources/Info.plist"))
        #expect(plist["CFBundleIconFile"] as? String == "AppIcon")
        let icon = try Data(contentsOf: root.appendingPathComponent("Resources/AppIcon.icns"))
        #expect(String(decoding: icon.prefix(4), as: UTF8.self) == "icns")
        // The source PNG is 1024 x 1024: the PNG header holds the width and height at bytes 16 to 23.
        let png = try Data(contentsOf: root.appendingPathComponent("Resources/AppIcon-1024.png"))
        let width = png[16..<20].reduce(0) { $0 << 8 | Int($1) }
        let height = png[20..<24].reduce(0) { $0 << 8 | Int($1) }
        #expect(width == 1024 && height == 1024)
    }

    @Test func infoPlistAsksMallocToSaveSpace() throws {
        // This setting cuts the idle memory of the app by about 15%. Measured with `footprint`.
        let plist = try readPlist(repoRoot().appendingPathComponent("Resources/Info.plist"))
        let environment = try #require(plist["LSEnvironment"] as? [String: String])
        #expect(environment["MallocSpaceEfficient"] == "1")
    }

    @Test func infoPlistDeclaresEnglishAsTheDefaultRegionAndTheSevenLanguages() throws {
        let plist = try readPlist(repoRoot().appendingPathComponent("Resources/Info.plist"))
        // English is the fallback for system texts when the Mac language is not one of ours.
        #expect(plist["CFBundleDevelopmentRegion"] as? String == "en")
        let languages = try #require(plist["CFBundleLocalizations"] as? [String])
        #expect(Set(languages) == Set(L10n.supportedLanguages))
        #expect(languages.count == 7)
    }

    @Test func makeAppScriptBuildsSignedBundle() throws {
        let root = repoRoot()
        let out = FileManager.default.temporaryDirectory
            .appendingPathComponent("pickmic-make-app-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: out) }

        // A fake build folder: the executable and, next to it, the SwiftPM resource bundle with texts.
        let build = FileManager.default.temporaryDirectory
            .appendingPathComponent("pickmic-build-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: build) }
        let resourceBundle = build.appendingPathComponent("Pickmic_PickmicL10n.bundle")
        try FileManager.default.createDirectory(
            at: resourceBundle.appendingPathComponent("en.lproj"), withIntermediateDirectories: true)
        try "\"popover.item.quit\" = \"Quit Pickmic\";\n".write(
            to: resourceBundle.appendingPathComponent("en.lproj/Localizable.strings"), atomically: true, encoding: .utf8)
        let fakeBinary = build.appendingPathComponent("Pickmic")
        try FileManager.default.copyItem(at: URL(fileURLWithPath: "/bin/echo"), to: fakeBinary)

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = [
            root.appendingPathComponent("scripts/make-app.sh").path,
            "--out", out.path, "--binary", fakeBinary.path,
        ]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        let output = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        process.waitUntilExit()
        #expect(process.terminationStatus == 0, "\(output)")

        let app = out.appendingPathComponent("Pickmic.app")
        let fm = FileManager.default
        #expect(fm.isExecutableFile(atPath: app.appendingPathComponent("Contents/MacOS/Pickmic").path))
        #expect(fm.fileExists(atPath: app.appendingPathComponent("Contents/Resources").path))
        let plist = try readPlist(app.appendingPathComponent("Contents/Info.plist"))
        #expect(plist["CFBundleIdentifier"] as? String == "app.pickmic.Pickmic")
        #expect(plist["LSUIElement"] as? Bool == true)

        // The icon travels with the app, and Info.plist names it.
        #expect(fm.fileExists(atPath: app.appendingPathComponent("Contents/Resources/AppIcon.icns").path))
        #expect(plist["CFBundleIconFile"] as? String == "AppIcon")

        // The texts travel with the app, in Contents/Resources (where L10n looks for them).
        #expect(fm.fileExists(atPath: app.appendingPathComponent(
            "Contents/Resources/Pickmic_PickmicL10n.bundle/en.lproj/Localizable.strings").path))
        // Each language has a folder in the app itself, so macOS translates its own words (menus, "Settings").
        for language in L10n.supportedLanguages {
            let strings = app.appendingPathComponent("Contents/Resources/\(language).lproj/InfoPlist.strings")
            let text = try String(contentsOf: strings, encoding: .utf8)
            #expect(text.contains("CFBundleName"), "\(language): InfoPlist.strings is missing")
        }

        let verify = Process()
        verify.executableURL = URL(fileURLWithPath: "/usr/bin/codesign")
        verify.arguments = ["--verify", "--strict", app.path]
        verify.standardError = Pipe()
        try verify.run()
        verify.waitUntilExit()
        #expect(verify.terminationStatus == 0)

        #expect(output.contains(app.path) || output.contains("Pickmic.app"))

        try fm.removeItem(at: out)
        #expect(!fm.fileExists(atPath: out.path))
    }
}
