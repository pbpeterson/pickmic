import Foundation
import Sparkle
import PickmicAppKit

/// The real `Updating`: a thin wrapper around Sparkle's standard updater and its standard windows.
@MainActor
final class SparkleUpdater: Updating {
    // The controller must stay alive for the whole run, or the scheduled checks stop.
    private let controller: SPUStandardUpdaterController

    init() {
        // Start right away. Sparkle asks the user for permission to check by itself on the second launch.
        controller = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )
    }

    var automaticallyChecksForUpdates: Bool {
        get { controller.updater.automaticallyChecksForUpdates }
        set { controller.updater.automaticallyChecksForUpdates = newValue }
    }

    var lastUpdateCheckDate: Date? { controller.updater.lastUpdateCheckDate }

    var canCheckForUpdates: Bool { controller.updater.canCheckForUpdates }

    func checkForUpdates() {
        controller.updater.checkForUpdates()
    }
}
