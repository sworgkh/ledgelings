import Foundation

/// Pasting several at once: rows of the picker are ticked, each wearing the number
/// of its turn (1, 2, 3…), and one paste puts them all down joined into one text,
/// in the order they were ticked.
///
/// Only words are joined. A ticked picture has no words to join, so it is left out
/// and the picker says so; files join as their paths. A protected snippet joins with
/// its own words, fetched from the secret store at the paste and never shown: the
/// picker keeps its dots, and the joined text is pasted concealed and taken off the
/// clipboard again, as a protected snippet always is.
extension Clipboard {
    /// What goes between two ticked entries.
    public enum JoinWith: String, CaseIterable, Sendable {
        case newLine, space, comma, nothing, custom

        public var title: String {
            switch self {
            case .newLine: tr("New line")
            case .space: tr("Space")
            case .comma: tr("Comma and space")
            case .nothing: tr("Nothing")
            case .custom: tr("My own")
            }
        }

        /// The separator itself; `custom` is the owner's own, `\n` and `\t` in it a new line and a tab.
        public func separator(custom: String) -> String {
            switch self {
            case .newLine: "\n"
            case .space: " "
            case .comma: ", "
            case .nothing: ""
            case .custom: custom.replacingOccurrences(of: "\\n", with: "\n").replacingOccurrences(of: "\\t", with: "\t")
            }
        }

        /// A saved name, or new line for one not known.
        public static func named(_ name: String) -> JoinWith { JoinWith(rawValue: name) ?? .newLine }
    }

    /// The rows ticked, in the order they were ticked.
    public struct Ticks: Equatable, Sendable {
        public private(set) var order: [UUID] = []

        public init(_ order: [UUID] = []) { self.order = order }

        public var isEmpty: Bool { order.isEmpty }
        public var count: Int { order.count }

        /// Ticks `id` as the last in turn, or unticks it, and the ones after it move up a place.
        public mutating func toggle(_ id: UUID) {
            if let at = order.firstIndex(of: id) { order.remove(at: at) } else { order.append(id) }
        }

        /// Its turn, from 1; nil when it is not ticked.
        public func number(of id: UUID) -> Int? { order.firstIndex(of: id).map { $0 + 1 } }

        /// Ticks on rows that no longer exist (a copy forgotten, a snippet deleted) go, the others keep their turn.
        public mutating func keep(only existing: Set<UUID>) { order.removeAll { !existing.contains($0) } }

        public mutating func clear() { order = [] }
    }

    /// The ticked entries as one text, ready to paste.
    public struct Gathered: Equatable, Sendable {
        public var text: String
        /// How many entries went into it.
        public var joined: Int
        /// Ticked pictures, which have no words and were left out.
        public var picturesLeftOut: Int
        /// It holds a protected snippet's words: pasted concealed, taken off the clipboard after.
        public var secret: Bool
    }

    /// Joins the entries `ticks` names, in their order, with `separator`. Words of a
    /// protected snippet come from `secretWords` (the secret store); a copy of them
    /// in the history makes the whole text secret too. Ticks on entries gone are skipped.
    public static func gather(_ ticks: Ticks, history: History, snippets: SnippetBook, separator: String,
                              secretWords: (Snippet) -> String) -> Gathered {
        var parts: [String] = [], pictures = 0, secret = false
        for id in ticks.order {
            if let clip = history.clips.first(where: { $0.id == id }) {
                if clip.kind == .image { pictures += 1; continue }
                if snippets.mask(for: clip) != nil { secret = true }
                parts.append(clip.text)
            } else if let snippet = snippets.snippet(id) {
                if snippet.protected { secret = true; parts.append(secretWords(snippet)) } else { parts.append(snippet.text) }
            }
        }
        return Gathered(text: parts.joined(separator: separator), joined: parts.count, picturesLeftOut: pictures, secret: secret)
    }

    // MARK: The picker's controls for it

    /// The tick box on every row and the button that pastes the ticked ones: a pixel
    /// picture of each (11×11, `#` ink, `.` paper) and, on hover, what it does and its key.
    public enum Button: String, CaseIterable, Sendable {
        case tick, pasteTicked

        /// The key, spelled out: nobody has to know what ⌘ is.
        public var key: String {
            switch self {
            case .tick: tr("Command + K")
            case .pasteTicked: tr("Command + Return")
            }
        }

        public var tooltip: String {
            switch self {
            case .tick: tr("Tick to paste together, in turn (%@)", key)
            case .pasteTicked: tr("Paste the ticked ones as one (%@)", key)
            }
        }

        public var icon: [String] {
            switch self {
            // An empty box: ticked, it fills and wears its turn.
            case .tick: ["...........", ".#########.", ".#.......#.", ".#.......#.", ".#.......#.", ".#.......#.", ".#.......#.",
                         ".#.......#.", ".#.......#.", ".#########.", "..........."]
            // Five short lines gathered by a bracket into one arrow: several become one.
            case .pasteTicked: ["###..#.....", ".....#.....", "###..#..#..", ".....#..##.", "###..######", ".....#..##.",
                                "###..#..#..", ".....#.....", "###..#.....", "...........", "..........."]
            }
        }
    }
}
