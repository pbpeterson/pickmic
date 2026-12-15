import SwiftUI
import PickmicL10n

// Menu (popover) components. Sizes, colors and text styles come from the Figma
// "1 - Design System" page. Public init signatures are the contract with the app target.

private extension View {
    /// One line of text with a fixed box height equal to the Figma line height.
    func menuText(_ style: PK.TextStyle, color: Color, alignment: Alignment = .leading) -> some View {
        self
            .font(style.font)
            .foregroundStyle(color)
            .lineLimit(1)
            .truncationMode(.tail)
            .frame(height: style.lineHeight, alignment: alignment)
    }
}

// MARK: - DeviceRow

/// Figma: component "Device row" (304 x 48). Variants: Selected Yes/No, State Default/Hover/Disabled.
public struct DeviceRow: View {
    public let title: String
    public let subtitle: String
    public let symbol: String        // SF Symbol name
    public let isSelected: Bool
    public let isEnabled: Bool

    // `State` is used without the `@State` attribute: the Command Line Tools have no SwiftUIMacros plugin.
    private let hoverState = State(initialValue: false)

    public init(title: String, subtitle: String, symbol: String, isSelected: Bool, isEnabled: Bool = true) {
        self.title = title; self.subtitle = subtitle; self.symbol = symbol
        self.isSelected = isSelected; self.isEnabled = isEnabled
    }

    public var body: some View {
        DeviceRowContent(
            title: title, subtitle: subtitle, symbol: symbol,
            isSelected: isSelected, isEnabled: isEnabled, isHovering: hoverState.wrappedValue
        )
        .onHover { hoverState.wrappedValue = $0 }
    }
}

/// Stateless drawing of a device row. The hover state is a parameter so tests can render every variant.
struct DeviceRowContent: View {
    static let checkSlot = PK.Size.deviceCheckSlot
    static let iconCircle = PK.Size.deviceIconCircle
    static let horizontalPadding = PK.Space.s3
    static let gap = PK.Space.s3

    let title: String
    let subtitle: String
    let symbol: String
    let isSelected: Bool
    let isEnabled: Bool
    let isHovering: Bool

    private var showsHover: Bool { isEnabled && isHovering }

    /// The localized text VoiceOver reads as the value of the row.
    static func accessibilityText(isSelected: Bool, subtitle: String) -> String {
        isSelected ? L10n.format(.accessibilitySelected, subtitle) : subtitle
    }

    private var titleColor: Color { isEnabled ? PK.Colors.textPrimary : PK.Colors.textDisabled }
    private var subtitleColor: Color { isEnabled ? PK.Colors.textSecondary : PK.Colors.textDisabled }

    private var circleFill: Color { isSelected ? PK.Colors.bgBrand : PK.Colors.bgSubtle }

    private var glyphColor: Color {
        if !isEnabled && !isSelected { return PK.Colors.textDisabled }
        return isSelected ? PK.Colors.iconOnBrand : PK.Colors.iconDefault
    }

    var body: some View {
        HStack(spacing: Self.gap) {
            // The slot is always laid out, so a selection change never moves anything.
            ZStack {
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: PK.Size.deviceCheckIcon, weight: .semibold))
                        .foregroundStyle(PK.Colors.iconDefault)
                }
            }
            .frame(width: Self.checkSlot, height: Self.checkSlot)

            Image(systemName: symbol)
                .font(.system(size: PK.Size.deviceIcon))
                .foregroundStyle(glyphColor)
                .frame(width: Self.iconCircle, height: Self.iconCircle)
                .background(Circle().fill(circleFill))

            VStack(alignment: .leading, spacing: PK.Space.s0) {
                Text(title).menuText(PK.Text.bodyM, color: titleColor)
                Text(subtitle).menuText(PK.Text.bodyXS, color: subtitleColor)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Self.horizontalPadding)
        .frame(maxWidth: .infinity)
        .frame(height: PK.Size.deviceRowHeight)
        .background(
            RoundedRectangle(cornerRadius: PK.Radius.md, style: .continuous)
                .fill(showsHover ? PK.Colors.bgHover : Color.clear)
        )
        .contentShape(RoundedRectangle(cornerRadius: PK.Radius.md, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(Self.accessibilityText(isSelected: isSelected, subtitle: subtitle))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - SectionHeader

/// Figma: component "Section header" (fill x 16: one Heading/H3 line, 12 pt side padding).
public struct SectionHeader: View {
    public let title: String
    public init(_ title: String) { self.title = title }
    public var body: some View {
        Text(title)
            .menuText(PK.Text.heading3, color: PK.Colors.textPrimary)
            .padding(.horizontal, PK.Space.s3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - MenuItemRow

/// Figma: component "Menu item" (304 x 28). Hover = brand fill with on-brand text.
public struct MenuItemRow: View {
    public let title: String
    public let shortcut: String?
    public let keyboardShortcut: KeyboardShortcut?
    public let action: () -> Void

    // See DeviceRow: `State` without the attribute, because the SwiftUIMacros plugin is missing.
    private let hoverState = State(initialValue: false)

    /// A row with a shortcut label that is only drawn. Pressing the keys does nothing.
    public init(_ title: String, shortcut: String? = nil, action: @escaping () -> Void) {
        self.title = title; self.shortcut = shortcut; self.keyboardShortcut = nil; self.action = action
    }

    /// A row whose label and key come from one shortcut, so the text never promises a key that does nothing.
    public init(_ title: String, keyboardShortcut: KeyboardShortcut, action: @escaping () -> Void) {
        self.title = title; self.shortcut = Self.label(for: keyboardShortcut)
        self.keyboardShortcut = keyboardShortcut; self.action = action
    }

    /// The label macOS menus draw for a shortcut, for example "⌘," or "⇧⌘Q".
    static func label(for shortcut: KeyboardShortcut) -> String {
        let modifiers = shortcut.modifiers
        var text = ""
        if modifiers.contains(.control) { text += "⌃" }
        if modifiers.contains(.option) { text += "⌥" }
        if modifiers.contains(.shift) { text += "⇧" }
        if modifiers.contains(.command) { text += "⌘" }
        return text + String(shortcut.key.character).uppercased()
    }

    public var body: some View {
        Button(action: action) {
            MenuItemRowContent(title: title, shortcut: shortcut, isHovering: hoverState.wrappedValue)
        }
        .buttonStyle(.plain)
        .keyboardShortcut(keyboardShortcut)
        .onHover { hoverState.wrappedValue = $0 }
    }
}

/// Stateless drawing of a menu item. The hover state is a parameter so tests can render it.
struct MenuItemRowContent: View {
    let title: String
    let shortcut: String?
    let isHovering: Bool

    var body: some View {
        HStack(spacing: PK.Space.s3) {
            Text(title)
                .menuText(PK.Text.bodyM, color: isHovering ? PK.Colors.textOnBrand : PK.Colors.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let shortcut {
                Text(shortcut)
                    .menuText(PK.Text.bodyS, color: isHovering ? PK.Colors.textOnBrand : PK.Colors.textSecondary,
                              alignment: .trailing)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
        .padding(.horizontal, PK.Space.s3)
        .frame(maxWidth: .infinity)
        .frame(height: PK.Size.menuItemHeight)
        .background(
            RoundedRectangle(cornerRadius: PK.Radius.md, style: .continuous)
                .fill(isHovering ? PK.Colors.bgBrand : Color.clear)
        )
        .contentShape(RoundedRectangle(cornerRadius: PK.Radius.md, style: .continuous))
    }
}

// MARK: - SectionDivider

/// Figma: component "Divider" (fill x 1).
public struct SectionDivider: View {
    public init() {}
    public var body: some View {
        Rectangle()
            .fill(PK.Colors.borderDefault)
            .frame(maxWidth: .infinity)
            .frame(height: PK.Size.dividerHeight)
            .accessibilityHidden(true)
    }
}

// MARK: - StatusBadge

/// Figma: component "Badge" (hug x 20). Variants: Neutral, Success, Brand.
public struct StatusBadge: View {
    public enum Style: Sendable { case neutral, success, brand }
    public let text: String
    public let style: Style
    public init(_ text: String, style: Style = .neutral) { self.text = text; self.style = style }

    private var fill: Color {
        switch style {
        case .neutral: PK.Colors.bgSubtle
        case .success: PK.Colors.bgSuccessSubtle
        case .brand: PK.Colors.bgBrandSubtle
        }
    }

    private var foreground: Color {
        switch style {
        case .neutral: PK.Colors.textSecondary
        case .success: PK.Colors.textSuccess
        case .brand: PK.Colors.textBrand
        }
    }

    public var body: some View {
        Text(text)
            .font(PK.Text.labelS.font)
            .foregroundStyle(foreground)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .frame(height: PK.Text.labelS.lineHeight)
            .padding(.horizontal, PK.Space.s2)
            .frame(height: PK.Size.badgeHeight)
            .background(Capsule().fill(fill))
    }
}

// MARK: - Glass

/// Glass surface for floating elements. See the "Liquid Glass" board in Figma.
public extension View {
    /// Applies the system Liquid Glass (`glassEffect`) in a rounded rectangle. Never use it on list rows.
    func pickmicGlass(cornerRadius: CGFloat = PK.Radius.xl) -> some View {
        glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
    }
}
