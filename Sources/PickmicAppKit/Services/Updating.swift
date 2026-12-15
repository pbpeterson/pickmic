import Foundation

/// Checks for and installs new versions of the app. The real one wraps Sparkle in the `PickmicApp` target,
/// so `PickmicAppKit` and its tests never link Sparkle.
///
/// Sparkle owns the first-run permission question and the "new version" window. This seam only covers
/// what the Settings section shows and does.
@MainActor
public protocol Updating: AnyObject {
    /// Check for updates once a day in the background. Persisted by the updater itself.
    var automaticallyChecksForUpdates: Bool { get set }
    /// The end of the last check, or nil when no check ran yet.
    var lastUpdateCheckDate: Date? { get }
    /// False while a check or an install runs. The "Check Now" button is disabled then.
    var canCheckForUpdates: Bool { get }
    /// Starts a check that the user asked for. The updater shows its own window with the result.
    func checkForUpdates()
}
