import Foundation

/// Pure index math for drag and drop reordering. Results follow SwiftUI `onMove` semantics.
enum ReorderMath {
    private static let prefix = "pickmic.row:"

    /// The `onMove` destination when the row at `from` is dropped on the row at `over`.
    /// The dragged row ends at index `over`. Returns `nil` when nothing moves.
    static func destination(from: Int, over: Int) -> Int? {
        if from == over { return nil }
        return over > from ? over + 1 : over
    }

    /// Text that carries the source index during a drag.
    static func payload(for index: Int) -> String { prefix + String(index) }

    /// Reads a source index from drag text. Returns `nil` for foreign text.
    static func index(fromPayload text: String) -> Int? {
        guard text.hasPrefix(prefix) else { return nil }
        return Int(text.dropFirst(prefix.count))
    }
}
