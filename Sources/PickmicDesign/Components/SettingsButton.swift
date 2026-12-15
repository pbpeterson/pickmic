import SwiftUI

/// Figma: component "Button", Variant=Secondary.
///
/// A capsule 28 high with 16 pt of padding on each side and ONE line of Label/L text. The width follows the
/// text. The focus state uses the default fill; the system draws the keyboard focus ring around it.
/// The text is passed in: this file has no strings.
public struct PickmicButton: View {
    /// The Figma states. Only the colors change between them, never a size.
    public enum Visual: Sendable, CaseIterable {
        case normal, hover, pressed, disabled

        /// Capsule fill: Default bg/subtle, Hover bg/hover, Pressed border/strong, Disabled bg/disabled.
        var fill: Color {
            switch self {
            case .normal: PK.Colors.bgSubtle
            case .hover: PK.Colors.bgHover
            case .pressed: PK.Colors.borderStrong
            case .disabled: PK.Colors.bgDisabled
            }
        }

        var textColor: Color { self == .disabled ? PK.Colors.textDisabled : PK.Colors.textPrimary }

        /// A disabled button ignores the pointer. Otherwise a press wins over a hover.
        static func make(isEnabled: Bool, isHovering: Bool, isPressed: Bool) -> Visual {
            guard isEnabled else { return .disabled }
            if isPressed { return .pressed }
            return isHovering ? .hover : .normal
        }
    }

    /// What the button looks like, without any behavior.
    struct Face: View {
        let title: String
        let visual: Visual

        init(_ title: String, visual: Visual) {
            self.title = title
            self.visual = visual
        }

        var body: some View {
            Text(title)
                .font(PK.Text.labelL.font)
                .foregroundStyle(visual.textColor)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(height: PK.Text.labelL.lineHeight)
                .padding(.horizontal, PK.Space.s4)
                .frame(height: PK.Size.buttonHeight)
                .background(visual.fill, in: Capsule())
                .contentShape(Capsule())
        }
    }

    /// Reads the pressed state from the button and draws the face.
    private struct Style: ButtonStyle {
        let title: String
        let isEnabled: Bool
        let isHovering: Bool

        func makeBody(configuration: Configuration) -> some View {
            Face(title, visual: .make(isEnabled: isEnabled, isHovering: isHovering, isPressed: configuration.isPressed))
        }
    }

    private let title: String
    private let isEnabled: Bool
    private let action: () -> Void

    // `State` without the attribute: the Command Line Tools have no SwiftUIMacros plugin.
    private let hoverState = State(initialValue: false)

    public init(_ title: String, isEnabled: Bool = true, action: @escaping () -> Void) {
        self.title = title; self.isEnabled = isEnabled; self.action = action
    }

    public var body: some View {
        Button(action: action) { EmptyView() }
            .buttonStyle(Style(title: title, isEnabled: isEnabled, isHovering: hoverState.wrappedValue))
            .disabled(!isEnabled)
            .fixedSize()
            .onHover { hoverState.wrappedValue = $0 }
            .accessibilityLabel(title)
    }
}

/// Figma: node "Update row": a "Setting row" (56 high, padding 16, gap 16) with a "Button" on the right
/// in place of the switch.
public struct SettingButtonRow: View {
    public let title: String
    public let detail: String
    public let buttonTitle: String
    public let isEnabled: Bool
    public let action: () -> Void

    public init(title: String, detail: String, buttonTitle: String, isEnabled: Bool, action: @escaping () -> Void) {
        self.title = title; self.detail = detail; self.buttonTitle = buttonTitle
        self.isEnabled = isEnabled; self.action = action
    }

    public var body: some View {
        HStack(spacing: PK.Space.s4) {
            SettingText(title: title, detail: detail)
            PickmicButton(buttonTitle, isEnabled: isEnabled, action: action)
        }
        .padding(.horizontal, PK.Space.s4)
        .frame(maxWidth: .infinity)
        .frame(height: PK.Size.settingRowHeight)
    }
}
