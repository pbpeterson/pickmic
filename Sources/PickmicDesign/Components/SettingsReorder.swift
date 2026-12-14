import Foundation

/// Pure index math for drag and drop reordering. Results follow SwiftUI `onMove` semantics.
enum ReorderMath {
    /// The `onMove` destination when the row at `from` is dropped on the row at `over`.
    /// The dragged row ends at index `over`. Returns `nil` when nothing moves.
    static func destination(from: Int, over: Int) -> Int? {
        if from == over { return nil }
        return over > from ? over + 1 : over
    }
}
