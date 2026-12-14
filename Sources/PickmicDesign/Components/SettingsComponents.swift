import SwiftUI
import PickmicL10n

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

    /// The localized text of the status badge.
    static func badgeText(isConnected: Bool) -> String {
        L10n.string(isConnected ? .badgeConnected : .badgeDisconnected)
    }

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
            StatusBadge(Self.badgeText(isConnected: isConnected), style: isConnected ? .success : .neutral)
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
            SettingText(title: title, detail: detail)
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

/// The two text lines on the left of a setting row: a title and a detail, one line each.
struct SettingText: View {
    let title: String
    let detail: String

    var body: some View {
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
///
/// The drag is live: the row follows the pointer, the other rows slide to make room, and the row
/// settles into its slot on release. `onMove` is called once, after the settle animation.
public struct ReorderableList<Item: Identifiable & Sendable, Row: View>: View {
    /// Seconds the settle animation takes. `onMove` runs after it.
    private static var settleDuration: Duration { .milliseconds(200) }

    private struct DragState: Equatable {
        var index: Int
        var translation: CGFloat
        var target: Int
        var isSettling = false
    }

    private let items: [Item]
    private let onMove: @MainActor (IndexSet, Int) -> Void
    private let row: (Item, Int) -> Row

    // `State` without the attribute: the Command Line Tools have no SwiftUIMacros plugin.
    private let dragState = State<DragState?>(initialValue: nil)
    private let measured = State<[Int: CGFloat]>(initialValue: [:])

    public init(
        items: [Item],
        onMove: @escaping @MainActor (IndexSet, Int) -> Void,
        @ViewBuilder row: @escaping (Item, Int) -> Row
    ) {
        self.items = items; self.onMove = onMove; self.row = row
    }

    /// Row heights: measured on screen, with the design heights as the first guess.
    private var layout: ReorderLayout {
        ReorderLayout(heights: items.indices.map { index in
            measured.wrappedValue[index] ?? PK.Size.priorityRowHeight + (index > 0 ? PK.Size.dividerHeight : 0)
        })
    }

    public var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                draggableRow(index: index, item: item)
            }
        }
        // New order arrived from the model: the rows are in their final places, so drop the offsets.
        .onChange(of: items.map(\.id)) { _, _ in finishSettling() }
    }

    private func draggableRow(index: Int, item: Item) -> some View {
        let state = dragState.wrappedValue
        let isDragged = state?.index == index
        let offset: CGFloat = {
            guard let state else { return 0 }
            return isDragged
                ? state.translation
                : layout.offset(forRow: index, dragging: state.index, target: state.target)
        }()
        // The dragged row sticks to the pointer (no animation); every other change glides.
        let animation: Animation? = (isDragged && state?.isSettling == false) ? nil : .smooth(duration: 0.2)

        return row(item, index)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                if measured.wrappedValue[index] != height { measured.wrappedValue[index] = height }
            }
            .background {
                if isDragged {
                    RoundedRectangle(cornerRadius: PK.Radius.md, style: .continuous)
                        .fill(PK.Colors.bgPopover)
                        .overlay(RoundedRectangle(cornerRadius: PK.Radius.md, style: .continuous)
                            .strokeBorder(PK.Colors.borderStrong, lineWidth: 1))
                }
            }
            .shadow(
                color: isDragged ? PK.Elevation.floatingShadow : .clear,
                radius: PK.Elevation.floatingRadius, y: PK.Elevation.floatingY
            )
            .offset(y: offset)
            .zIndex(isDragged ? 1 : 0)
            .animation(animation, value: state)
            .gesture(
                DragGesture(minimumDistance: 3, coordinateSpace: .global)
                    .onChanged { value in dragChanged(index: index, translation: value.translation.height) }
                    .onEnded { value in dragEnded(index: index, translation: value.translation.height) }
            )
    }

    private func dragChanged(index: Int, translation: CGFloat) {
        if dragState.wrappedValue?.isSettling == true { return }
        let layout = layout
        let clamped = layout.clampedTranslation(dragging: index, translation: translation)
        dragState.wrappedValue = DragState(
            index: index,
            translation: clamped,
            target: layout.targetIndex(dragging: index, translation: clamped)
        )
    }

    private func dragEnded(index: Int, translation: CGFloat) {
        guard dragState.wrappedValue?.isSettling != true else { return }
        let layout = layout
        let clamped = layout.clampedTranslation(dragging: index, translation: translation)
        let target = layout.targetIndex(dragging: index, translation: clamped)
        guard target != index, let destination = ReorderMath.destination(from: index, over: target) else {
            dragState.wrappedValue = nil   // glides back to its own slot
            return
        }
        // Glide to the target slot first, then tell the owner. The offsets stay until the new order arrives.
        dragState.wrappedValue = DragState(
            index: index, translation: layout.settleOffset(from: index, to: target), target: target, isSettling: true
        )
        let onMove = onMove
        let settle = Self.settleDuration
        Task { @MainActor in
            try? await Task.sleep(for: settle)
            onMove(IndexSet(integer: index), destination)
            // Safety net: if the owner never changes the order, do not leave the row displaced.
            try? await Task.sleep(for: .milliseconds(600))
            finishSettling()
        }
    }

    private func finishSettling() {
        guard dragState.wrappedValue?.isSettling == true else { return }
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { dragState.wrappedValue = nil }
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
