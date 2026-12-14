import Testing
import CoreGraphics
@testable import PickmicDesign

/// Rows of the priority list: the first is 56 high, the next ones are 57 (a 1 pt divider on top).
private let heights: [CGFloat] = [56, 57, 57]

@Suite("Reorder layout") struct ReorderLayoutTests {
    private let layout = ReorderLayout(heights: heights)

    @Test func originsAreTheSumOfThePreviousHeights() {
        #expect(layout.origin(0) == 0)
        #expect(layout.origin(1) == 56)
        #expect(layout.origin(2) == 113)
        #expect(layout.totalHeight == 170)
    }

    @Test(arguments: [
        // (dragged row, translation, expected target)
        (0, CGFloat(0), 0),
        (0, CGFloat(20), 0),        // center at 48, still in slot 0
        (0, CGFloat(29), 1),        // center at 57, crossed into slot 1
        (0, CGFloat(90), 2),        // center at 118, slot 2
        (0, CGFloat(500), 2),       // far below: stays at the last slot
        (2, CGFloat(0), 2),
        (2, CGFloat(-30), 1),       // center at 141 - 30 = 111, slot 1
        (2, CGFloat(-120), 0),
        (2, CGFloat(-900), 0),      // far above: stays at the first slot
        (1, CGFloat(-10), 1),       // center at 84.5 - 10 = 74.5, still in slot 1
        (1, CGFloat(-30), 0),       // center at 54.5, crossed into slot 0
    ])
    func targetIndexFollowsTheCenterOfTheDraggedRow(_ dragged: Int, _ translation: CGFloat, _ expected: Int) {
        #expect(layout.targetIndex(dragging: dragged, translation: translation) == expected)
    }

    @Test func rowsBetweenMoveUpWhenDraggingDown() {
        // Row 0 dragged to slot 2: rows 1 and 2 move up by the height of row 0.
        #expect(layout.offset(forRow: 1, dragging: 0, target: 2) == -56)
        #expect(layout.offset(forRow: 2, dragging: 0, target: 2) == -56)
    }

    @Test func rowsBetweenMoveDownWhenDraggingUp() {
        // Row 2 dragged to slot 0: rows 0 and 1 move down by the height of row 2.
        #expect(layout.offset(forRow: 0, dragging: 2, target: 0) == 57)
        #expect(layout.offset(forRow: 1, dragging: 2, target: 0) == 57)
    }

    @Test func rowsOutsideTheRangeDoNotMove() {
        #expect(layout.offset(forRow: 0, dragging: 0, target: 1) == 0)
        #expect(layout.offset(forRow: 2, dragging: 0, target: 1) == 0)
        #expect(layout.offset(forRow: 0, dragging: 1, target: 1) == 0)
        #expect(layout.offset(forRow: 2, dragging: 2, target: 2) == 0)
    }

    @Test func translationStaysInsideTheList() {
        #expect(layout.clampedTranslation(dragging: 0, translation: -40) == 0)
        #expect(layout.clampedTranslation(dragging: 0, translation: 40) == 40)
        #expect(layout.clampedTranslation(dragging: 0, translation: 900) == 114)  // 170 total - 56 own height
        #expect(layout.clampedTranslation(dragging: 2, translation: -900) == -113)
        #expect(layout.clampedTranslation(dragging: 2, translation: 30) == 0)
    }

    @Test func settleOffsetIsTheDistanceBetweenTheTwoSlots() {
        #expect(layout.settleOffset(from: 0, to: 2) == 113)
        #expect(layout.settleOffset(from: 2, to: 0) == -113)
        #expect(layout.settleOffset(from: 1, to: 1) == 0)
    }

    @Test func emptyAndSingleRowListsAreSafe() {
        let one = ReorderLayout(heights: [56])
        #expect(one.targetIndex(dragging: 0, translation: 300) == 0)
        #expect(one.clampedTranslation(dragging: 0, translation: 300) == 0)
        #expect(ReorderLayout(heights: []).totalHeight == 0)
    }
}
