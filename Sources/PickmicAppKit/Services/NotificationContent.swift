import PickmicCore

/// Builds the user-visible notification text for a switch outcome.
public enum NotificationContent {
    /// Returns the title and body for `outcome`, or `nil` when nothing should be shown.
    public static func make(for outcome: SwitchOutcome) -> (title: String, body: String)? {
        switch outcome {
        case .none:
            return nil
        case .kept(let current, let ignored):
            return (
                "Microfone mantido",
                "\(ignored.name) conectado. Mantendo \(current.name) como entrada."
            )
        case .switched(let to, _):
            return ("Microfone trocado", "Usando \(to.name) como entrada.")
        }
    }
}
