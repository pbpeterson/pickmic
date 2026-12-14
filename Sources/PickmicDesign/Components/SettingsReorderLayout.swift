import CoreGraphics

/// Geometry of a list of rows while one row is dragged. Pure math, no views, so it is easy to test.
/// A "slot" is the place of a row in the original order. Slot `i` starts at `origin(i)`.
struct ReorderLayout: Equatable {
    /// Height of each row, top to bottom.
    let heights: [CGFloat]

    /// Sum of all heights.
    var totalHeight: CGFloat { heights.reduce(0, +) }

    /// Top edge of slot `index`.
    func origin(_ index: Int) -> CGFloat {
        heights.prefix(max(0, min(index, heights.count))).reduce(0, +)
    }

    /// The slot that holds the center of the dragged row after it moved by `translation`.
    /// The result is always a valid index (the first or the last slot at the edges).
    func targetIndex(dragging index: Int, translation: CGFloat) -> Int {
        guard heights.indices.contains(index) else { return index }
        let center = origin(index) + heights[index] / 2 + clampedTranslation(dragging: index, translation: translation)
        for slot in heights.indices where center < origin(slot) + heights[slot] {
            return slot
        }
        return heights.count - 1
    }

    /// Keeps the dragged row inside the list: it cannot go above the first slot or below the last one.
    func clampedTranslation(dragging index: Int, translation: CGFloat) -> CGFloat {
        guard heights.indices.contains(index) else { return 0 }
        let lowest = -origin(index)
        let highest = totalHeight - origin(index) - heights[index]
        return min(max(translation, lowest), highest)
    }

    /// Vertical offset of a row that is NOT dragged: it makes room for the dragged row.
    func offset(forRow row: Int, dragging index: Int, target: Int) -> CGFloat {
        guard heights.indices.contains(index), row != index else { return 0 }
        if index < target, row > index, row <= target { return -heights[index] }
        if index > target, row >= target, row < index { return heights[index] }
        return 0
    }

    /// Distance the dragged row travels to go from its slot to the target slot.
    func settleOffset(from index: Int, to target: Int) -> CGFloat {
        origin(target) - origin(index)
    }
}
