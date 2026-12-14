import AppKit
import SwiftUI
import Testing
import PickmicL10n
@testable import PickmicDesign

// Numbers come from the Figma snapshots: "Priority row" 56, "Setting row" 56, "Switch" 38x22,
// "List group" (3 rows of 56 plus 2 dividers of 1 = 170), content width 512.

@MainActor
private func fittingSize<V: View>(_ view: V, width: CGFloat = 512) -> CGSize {
    let host = NSHostingView(rootView: view.frame(width: width))
    return host.fittingSize
}

@MainActor
@Suite("Settings components sizes")
struct SettingsSizeTests {
    @Test("Figma token numbers")
    func tokens() {
        #expect(PK.Size.priorityRowHeight == 56)
        #expect(PK.Size.settingRowHeight == 56)
        #expect(PK.Size.switchWidth == 38)
        #expect(PK.Size.switchHeight == 22)
        #expect(PK.Size.priorityGrip == 20)
        #expect(PK.Size.priorityNumberSlot == 16)
        #expect(PK.Size.deviceIconCircle == 32)
        #expect(PK.Size.deviceIcon == 18)
        #expect(PK.Size.settingsContentWidth == 512)
        #expect(PK.Radius.lg == 14)
    }

    @Test("Priority row is 512x56 when connected", arguments: [true, false])
    func priorityRow(connected: Bool) {
        let row = PriorityRow(
            position: 1, title: "Microfone integrado", subtitle: "MacBook Pro",
            symbol: "laptopcomputer", isConnected: connected
        )
        let size = fittingSize(row)
        #expect(size.width == 512)
        #expect(size.height == 56)
    }

    @Test("Status badge and switch texts come from the catalog")
    func localizedTexts() {
        #expect(PriorityRow.badgeText(isConnected: true) == L10n.string(.badgeConnected))
        #expect(PriorityRow.badgeText(isConnected: false) == L10n.string(.badgeDisconnected))
        #expect(PickmicSwitchStyle.accessibilityText(isOn: true) == L10n.string(.accessibilityOn))
        #expect(PickmicSwitchStyle.accessibilityText(isOn: false) == L10n.string(.accessibilityOff))
    }

    @Test("Priority row stays 56 high with a very long title")
    func priorityRowLongText() {
        let row = PriorityRow(
            position: 3, title: String(repeating: "Microfone muito longo ", count: 8),
            subtitle: String(repeating: "Subtitulo ", count: 20),
            symbol: "mic", isConnected: false
        )
        #expect(fittingSize(row).height == 56)
    }

    @Test("Setting row is 512x56 with the switch on and off", arguments: [true, false])
    func settingRow(isOn: Bool) {
        let row = SettingRow(
            title: "Abrir ao iniciar sessão", detail: "O Pickmic começa junto com o Mac.",
            isOn: .constant(isOn)
        )
        let size = fittingSize(row)
        #expect(size.width == 512)
        #expect(size.height == 56)
    }

    @Test("The switch box has the same size on and off")
    func switchSize() {
        let on = fittingSize(Toggle("", isOn: .constant(true)).labelsHidden().toggleStyle(PickmicSwitchStyle()), width: 100)
        let off = fittingSize(Toggle("", isOn: .constant(false)).labelsHidden().toggleStyle(PickmicSwitchStyle()), width: 100)
        #expect(on == off)
        #expect(on.height == 22)
    }

    @Test("List group of three rows is 512x170")
    func listGroup() {
        let group = ListGroup {
            SettingRow(title: "A", detail: "a", isOn: .constant(true))
            SettingRow(title: "B", detail: "b", isOn: .constant(false))
            SettingRow(title: "C", detail: "c", isOn: .constant(true))
        }
        let size = fittingSize(group)
        #expect(size.width == 512)
        let expected: CGFloat = 3 * 56 + 2
        #expect(size.height == expected)
    }

    @Test("Section title fills the width and has a stable height")
    func sectionTitle() {
        let size = fittingSize(SectionTitle("Geral", detail: "Como o Pickmic se comporta no dia a dia."))
        #expect(size.width == 512)
        let expected: CGFloat = 20 + 4 + 16
        #expect(size.height == expected)
    }

    @Test("Reorderable list stacks rows without gap")
    func reorderableList() {
        struct Item: Identifiable, Sendable { let id: Int }
        let list = ReorderableList(items: (0..<3).map(Item.init), onMove: { _, _ in }) { item, index in
            PriorityRow(
                position: index + 1, title: "Mic \(item.id)", subtitle: "USB",
                symbol: "mic", isConnected: true
            )
        }
        let expected: CGFloat = 3 * 56
        #expect(fittingSize(list).height == expected)
    }
}

@Suite("Reorder math")
struct ReorderMathTests {
    @Test("Same place gives no move")
    func samePlace() {
        #expect(ReorderMath.destination(from: 2, over: 2) == nil)
    }

    @Test("First to last")
    func firstToLast() {
        #expect(ReorderMath.destination(from: 0, over: 3) == 4)
    }

    @Test("Last to first")
    func lastToFirst() {
        #expect(ReorderMath.destination(from: 3, over: 0) == 0)
    }

    @Test("Adjacent down and up")
    func adjacent() {
        #expect(ReorderMath.destination(from: 1, over: 2) == 3)
        #expect(ReorderMath.destination(from: 2, over: 1) == 1)
    }

    @Test("Result matches SwiftUI move semantics", arguments: [(0, 3), (3, 0), (1, 2), (2, 1), (0, 1), (1, 3)])
    func appliesLikeOnMove(from: Int, over: Int) throws {
        var items = ["a", "b", "c", "d"]
        let moved = items[from]
        let destination = try #require(ReorderMath.destination(from: from, over: over))
        items.move(fromOffsets: IndexSet(integer: from), toOffset: destination)
        #expect(items.firstIndex(of: moved) == over)
    }

    @Test("Payload round trip and rejection of foreign text")
    func payload() {
        #expect(ReorderMath.index(fromPayload: ReorderMath.payload(for: 4)) == 4)
        #expect(ReorderMath.index(fromPayload: "hello") == nil)
        #expect(ReorderMath.index(fromPayload: "pickmic.row:x") == nil)
    }
}
