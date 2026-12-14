import SwiftUI
import PickmicL10n

/// Figma: component "Switch". 38x22 capsule, 2 pt inset, 18 pt white knob with Elevation/1 shadow.
/// The box never changes size: only the knob offset and the fill change.
public struct PickmicSwitchStyle: ToggleStyle {
    private static let inset = PK.Space.half
    private static let knob = PK.Size.switchHeight - 2 * PK.Space.half

    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        let travel = PK.Size.switchWidth - 2 * Self.inset - Self.knob
        Button {
            configuration.isOn.toggle()
        } label: {
            Capsule()
                .fill(configuration.isOn ? PK.Colors.bgSuccess : PK.Colors.borderStrong)
                .frame(width: PK.Size.switchWidth, height: PK.Size.switchHeight)
                .overlay(alignment: .leading) {
                    Circle()
                        .fill(PK.Colors.textOnBrand)
                        .frame(width: Self.knob, height: Self.knob)
                        .shadow(color: .black.opacity(0.35), radius: 1.5, x: 0, y: 1) // Elevation/1: blur 3
                        .offset(x: Self.inset + (configuration.isOn ? travel : 0))
                }
                .animation(.easeOut(duration: 0.15), value: configuration.isOn)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(Self.accessibilityText(isOn: configuration.isOn))
    }

    /// The localized text VoiceOver reads for the switch.
    static func accessibilityText(isOn: Bool) -> String {
        L10n.string(isOn ? .accessibilityOn : .accessibilityOff)
    }
}
