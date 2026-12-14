import Foundation

/// Decides which input device should be the default. Pure function, no I/O.
public enum PriorityPolicy {
    /// The first connected device that is in `priority` wins (in priority order). Connected devices
    /// that are not in `priority` rank below every listed device, in the order given by `connected`.
    /// Returns nil when nothing is connected.
    public static func desiredInput(priority: [String], connected: [AudioDevice]) -> AudioDevice? {
        for uid in priority {
            if let device = connected.first(where: { $0.id == uid }) { return device }
        }
        return connected.first { !priority.contains($0.id) }
    }
}
