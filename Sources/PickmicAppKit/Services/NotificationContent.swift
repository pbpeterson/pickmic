import PickmicCore
import PickmicL10n

/// Builds the user-visible notification text for a switch outcome.
public enum NotificationContent {
    /// Returns the title and body for `outcome`, or `nil` when nothing should be shown.
    public static func make(for outcome: SwitchOutcome) -> (title: String, body: String)? {
        switch outcome {
        case .none:
            return nil
        case .kept(let current, let ignored):
            return (
                L10n.string(.notificationKeptTitle),
                L10n.format(.notificationKeptBody, ignored.name, current.name)
            )
        case .switched(let to, _):
            return (L10n.string(.notificationSwitchedTitle), L10n.format(.notificationSwitchedBody, to.name))
        case .disconnected(let lost, let now):
            return (
                L10n.string(.notificationSwitchedTitle),
                L10n.format(.notificationDisconnectedBody, lost.name, now.name)
            )
        case .connected(let device):
            return (L10n.string(.notificationSwitchedTitle), L10n.format(.notificationConnectedBody, device.name))
        }
    }
}
