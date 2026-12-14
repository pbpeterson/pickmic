import Foundation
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
        #expect(plist["CFBundleShortVersionString"] as? String == "0.1.0")
        #expect(plist["CFBundleVersion"] as? String == "1")
        #expect(plist["LSMinimumSystemVersion"] as? String == "26.0")
        #expect(plist["LSUIElement"] as? Bool == true)
        #expect(plist["NSHumanReadableCopyright"] as? String == "Pickmic")
    }

    @Test func makeAppScriptBuildsSignedBundle() throws {
        let root = repoRoot()
        let out = FileManager.default.temporaryDirectory
            .appendingPathComponent("pickmic-make-app-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: out) }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = [
            root.appendingPathComponent("scripts/make-app.sh").path,
            "--out", out.path, "--binary", "/bin/echo",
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
