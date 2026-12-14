import AppKit
import SwiftUI

/// Figma: component "Pop-up button" (variants Default, Hover, Open, Disabled).
///
/// A capsule of exactly 168 x 28 in every state and for every text: padding 12, gap 8, ONE line of
/// Label/L text (cut with "…" when too long) and a trailing chevron. The box never changes size, so
/// a longer language name can never move another view. The text is passed in: this file has no strings.
public struct PopUpButton: View {
    /// The four Figma variants. Only the colors change between them, never a size.
    public enum Visual: Sendable, CaseIterable {
        case normal, hover, open, disabled

        /// Capsule fill: Default bg/subtle, Hover bg/hover, Open bg/disabled, Disabled bg/subtle.
        var fill: Color {
            switch self {
            case .normal, .disabled: PK.Colors.bgSubtle
            case .hover: PK.Colors.bgHover
            case .open: PK.Colors.bgDisabled
            }
        }

        var textColor: Color { self == .disabled ? PK.Colors.textDisabled : PK.Colors.textPrimary }
        var chevronColor: Color { self == .disabled ? PK.Colors.textDisabled : PK.Colors.iconMuted }
    }

    private let text: String
    private let visual: Visual

    public init(_ text: String, visual: Visual = .normal) {
        self.text = text
        self.visual = visual
    }

    public var body: some View {
        HStack(spacing: PK.Space.s2) {
            Text(text)
                .font(PK.Text.labelL.font)
                .foregroundStyle(visual.textColor)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: PK.Text.labelL.lineHeight)
            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: PK.Size.popUpChevron * 0.8, weight: .semibold))
                .foregroundStyle(visual.chevronColor)
                .frame(width: PK.Size.popUpChevron, height: PK.Size.popUpChevron)
        }
        .padding(.horizontal, PK.Space.s3)
        .frame(width: PK.Size.popUpWidth, height: PK.Size.popUpHeight)
        .background(visual.fill, in: RoundedRectangle(cornerRadius: PK.Radius.full, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: PK.Radius.full, style: .continuous))
    }
}

/// Figma: node "Language row": a "Setting row" (56 high, padding 16, gap 16) with a pop-up button on the right.
///
/// The open list is the native macOS menu (keyboard, VoiceOver, Esc and click-outside come with it).
/// Its content follows the Figma "Language menu": the automatic choice, a divider, then the options,
/// with a check on the selected one. `selection == nil` is the automatic choice.
public struct PopUpPickerRow: View {
    /// One choice of the menu. `title` is shown as is (it is already in the right language).
    public struct Option: Identifiable, Sendable, Equatable {
        public let id: String
        public let title: String
        public init(id: String, title: String) { self.id = id; self.title = title }
    }

    public let title: String
    public let detail: String
    public let automaticTitle: String
    public let options: [Option]
    private let selection: Binding<String?>

    // `State` without the attribute: the Command Line Tools have no SwiftUIMacros plugin.
    private let hoverState = State(initialValue: false)
    private let openState = State(initialValue: false)

    public init(
        title: String,
        detail: String,
        automaticTitle: String,
        options: [Option],
        selection: Binding<String?>
    ) {
        self.title = title; self.detail = detail; self.automaticTitle = automaticTitle
        self.options = options; self.selection = selection
    }

    /// The text of the pop-up: the automatic title, or the title of the selected option.
    /// An id that is not in `options` shows the automatic title, never a raw id.
    static func valueLabel(selection: String?, automaticTitle: String, options: [Option]) -> String {
        guard let selection, let option = options.first(where: { $0.id == selection }) else { return automaticTitle }
        return option.title
    }

    private var visual: PopUpButton.Visual {
        if openState.wrappedValue { return .open }
        return hoverState.wrappedValue ? .hover : .normal
    }

    public var body: some View {
        let value = Self.valueLabel(selection: selection.wrappedValue, automaticTitle: automaticTitle, options: options)
        HStack(spacing: PK.Space.s4) {
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(PK.Text.bodyM.font)
                    .foregroundStyle(PK.Colors.textPrimary)
                    .lineLimit(1)
                    .frame(height: PK.Text.bodyM.lineHeight)
                Text(detail)
                    .font(PK.Text.bodyS.font)
                    .foregroundStyle(PK.Colors.textSecondary)
                    .lineLimit(1)
                    .frame(height: PK.Text.bodyS.lineHeight)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Menu {
                Picker(automaticTitle, selection: selection) {
                    Text(automaticTitle).tag(String?.none)
                }
                .pickerStyle(.inline)
                .labelsHidden()
                Divider()
                Picker(title, selection: selection) {
                    ForEach(options) { option in
                        Text(option.title).tag(Optional(option.id))
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } label: {
                PopUpButton(value, visual: visual)
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .fixedSize()
            .onHover { hoverState.wrappedValue = $0 }
            // The pointer is on the pop-up when its menu starts: that menu is ours, so draw the Open variant.
            .onReceive(NotificationCenter.default.publisher(for: NSMenu.didBeginTrackingNotification)) { _ in
                if hoverState.wrappedValue { openState.wrappedValue = true }
            }
            .onReceive(NotificationCenter.default.publisher(for: NSMenu.didEndTrackingNotification)) { _ in
                openState.wrappedValue = false
            }
            .accessibilityLabel(title)
            .accessibilityValue(value)
        }
        .padding(.horizontal, PK.Space.s4)
        .frame(maxWidth: .infinity)
        .frame(height: PK.Size.settingRowHeight)
    }
}
