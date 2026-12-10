import Combine
import Foundation
import LedgelingsCore

/// Where the hanukkiah and the tree stand and whether they are out (`holidays.json`), loaded once and saved on
/// every change, so a prop the owner put away stays away after a relaunch.
@MainActor
final class HolidayBook: ObservableObject {
    let store: Holidays.Store
    @Published private(set) var book: Holidays.Book

    init(directory: URL = SpendLedger.defaultDirectory) {
        store = Holidays.Store(directory: directory)
        book = store.load()
    }

    var file: URL { store.file }

    func change(_ edit: (inout Holidays.Book) -> Void) {
        var copy = book
        edit(&copy)
        guard copy != book else { return }
        book = copy
        do { try store.save(book) } catch {
            FileHandle.standardError.write(Data("Ledgelings holidays: \(error)\n".utf8))
        }
    }
}
