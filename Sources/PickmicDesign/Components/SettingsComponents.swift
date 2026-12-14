import SwiftUI

// STUBS written by main to fix the public API. OWNER: agent-design-settings replaces the bodies.
// Rule: the init signatures below are the contract. Do not change them without a REQUESTS.md note.

/// Figma: component "Priority row" (fill x 56). Variants: Connected Yes/No, State Default/Hover/Dragging.
public struct PriorityRow: View {
    public let position: Int
    public let title: String
    public let subtitle: String
    public let symbol: String        // SF Symbol name
    public let isConnected: Bool

    public init(position: Int, title: String, subtitle: String, symbol: String, isConnected: Bool) {
        self.position = position; self.title = title; self.subtitle = subtitle
        self.symbol = symbol; self.isConnected = isConnected
    }

    // The `@State` macro plugin is missing with only the Command Line Tools, so use the storage type directly.
    private let hoverState = State(initialValue: false)
    private var isHovering: Bool { hoverState.wrappedValue }

    public var body: some View {
        HStack(spacing: PK.Space.s3) {
            Image(systemName: "line.3.horizontal")
                .font(.system(size: PK.Size.priorityGrip * 0.8))
                .foregroundStyle(PK.Colors.iconMuted)
                .frame(width: PK.Size.priorityGrip, height: PK.Size.priorityGrip)
            Text(String(position))
                .font(PK.Text.labelM.font)
                .foregroundStyle(PK.Colors.textSecondary)
                .frame(width: PK.Size.priorityNumberSlot, height: PK.Text.labelM.lineHeight)
            Image(systemName: symbol)
                .font(.system(size: PK.Size.deviceIcon * 0.8))
                .foregroundStyle(isConnected ? PK.Colors.iconDefault : PK.Colors.iconMuted)
                .frame(width: PK.Size.deviceIconCircle, height: PK.Size.deviceIconCircle)
                .background(PK.Colors.bgSubtle, in: Circle())
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(PK.Text.bodyM.font)
                    .foregroundStyle(isConnected ? PK.Colors.textPrimary : PK.Colors.textSecondary)
                    .lineLimit(1)
                    .frame(height: PK.Text.bodyM.lineHeight)
                Text(subtitle)
                    .font(PK.Text.bodyXS.font)
                    .foregroundStyle(PK.Colors.textSecondary)
                    .lineLimit(1)
                    .frame(height: PK.Text.bodyXS.lineHeight)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // needs agent-design-menu (final badge visuals)
            if isConnected {
                StatusBadge("Conectado", style: .success)
            } else {
                StatusBadge("Desconectado", style: .neutral)
            }
        }
        .padding(.horizontal, PK.Space.s4)
        .frame(maxWidth: .infinity)
        .frame(height: PK.Size.priorityRowHeight)
        .background(
            RoundedRectangle(cornerRadius: PK.Radius.md).fill(isHovering ? PK.Colors.bgHover : .clear)
        )
        .contentShape(Rectangle())
        .onHover { hoverState.wrappedValue = $0 }
    }
}

/// Figma: component "Setting row" (fill x 56) with a "Switch" on the right.
public struct SettingRow: View {
    public let title: String
    public let detail: String
    @Binding public var isOn: Bool

    public init(title: String, detail: String, isOn: Binding<Bool>) {
        self.title = title; self.detail = detail; self._isOn = isOn
    }

    public var body: some View {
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
            Toggle(title, isOn: $isOn)
                .labelsHidden()
                .toggleStyle(PickmicSwitchStyle())
                .accessibilityLabel(title)
        }
        .padding(.horizontal, PK.Space.s4)
        .frame(maxWidth: .infinity)
        .frame(height: PK.Size.settingRowHeight)
    }
}

/// Figma: frame "List group": fill color/bg/subtle, radius lg (14), clips content, 1 px dividers between rows.
public struct ListGroup<Content: View>: View {
    private let content: Content
    public init(@ViewBuilder content: () -> Content) { self.content = content() }

    public var body: some View {
        VStack(spacing: 0) {
            Group(subviews: content) { subviews in
                ForEach(subviews.indices, id: \.self) { index in
                    if index > 0 {
                        SectionDivider() // needs agent-design-menu
                    }
                    subviews[index]
                }
            }
        }
        .frame(maxWidth: .infinity)
        .background(PK.Colors.bgSubtle)
        .clipShape(RoundedRectangle(cornerRadius: PK.Radius.lg))
    }
}

/// Rows inside a ListGroup that the user can drag to reorder (Figma "Priority row" grip).
/// `onMove` has the same meaning as SwiftUI `onMove`: `(offsets, destination)`.
public struct ReorderableList<Item: Identifiable & Sendable, Row: View>: View {
    private let items: [Item]
    private let onMove: (IndexSet, Int) -> Void
    private let row: (Item, Int) -> Row

    public init(
        items: [Item],
        onMove: @escaping (IndexSet, Int) -> Void,
        @ViewBuilder row: @escaping (Item, Int) -> Row
    ) {
        self.items = items; self.onMove = onMove; self.row = row
    }

    public var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                row(item, index)
                    .draggable(ReorderMath.payload(for: index))
                    .dropDestination(for: String.self) { payloads, _ in
                        guard let text = payloads.first,
                              let from = ReorderMath.index(fromPayload: text),
                              items.indices.contains(from),
                              let destination = ReorderMath.destination(from: from, over: index)
                        else { return false }
                        onMove(IndexSet(integer: from), destination)
                        return true
                    }
            }
        }
    }
}

/// Figma: frame "Section title" (Heading/H2 + Body/S secondary, gap 4).
public struct SectionTitle: View {
    public let title: String
    public let detail: String
    public init(_ title: String, detail: String) { self.title = title; self.detail = detail }
    public var body: some View {
        VStack(alignment: .leading, spacing: PK.Space.s1) {
            Text(title)
                .font(PK.Text.heading2.font)
                .foregroundStyle(PK.Colors.textPrimary)
                .frame(height: PK.Text.heading2.lineHeight)
            Text(detail)
                .font(PK.Text.bodyS.font)
                .foregroundStyle(PK.Colors.textSecondary)
                .frame(height: PK.Text.bodyS.lineHeight)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
