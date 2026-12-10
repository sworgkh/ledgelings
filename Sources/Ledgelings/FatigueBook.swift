import Combine
import Foundation
import LedgelingsCore

/// Every fatigue check (§7.21), kept in `fatigue.json` beside the chat log and
/// saved on every change. Nothing leaves the Mac.
@MainActor
final class FatigueBook: ObservableObject {
    let store: Fatigue.Store
    @Published private(set) var book: Fatigue.Book

    init(directory: URL = SpendLedger.defaultDirectory) {
        store = Fatigue.Store(directory: directory)
        book = store.load()
    }

    var sessions: [Fatigue.Session] { book.sessions }

    func change(_ edit: (inout Fatigue.Book) -> Void) {
        edit(&book)
        do { try store.save(book) } catch { NSLog("Ledgelings: fatigue checks not saved: \(error)") }
    }

    func add(_ session: Fatigue.Session) { change { $0.add(session) } }
    func remove(_ id: UUID) { change { $0.remove(id) } }

    /// Sessions from a file, CSV or JSON, merged by id: the number added.
    func importFile(_ url: URL) throws -> Int {
        let data = try Data(contentsOf: url)
        let sessions: [Fatigue.Session]
        if url.pathExtension.lowercased() == "csv" {
            sessions = try Fatigue.fromCSV(String(decoding: data, as: UTF8.self))
        } else {
            sessions = try Fatigue.decode(data).sessions
        }
        var added = 0
        change { added = $0.merge(sessions) }
        return added
    }

    func export(to url: URL) throws {
        if url.pathExtension.lowercased() == "csv" {
            try Data(Fatigue.csv(book.sessions).utf8).write(to: url, options: .atomic)
        } else {
            try Fatigue.encode(book).write(to: url, options: .atomic)
        }
    }
}
