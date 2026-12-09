import Foundation

/// The release review (2026-12-09): what the lists in Inställningar say when what is saved on the phone cannot be
/// read or written (memories, history, notes, own commands, material, course goals). One line a person can read,
/// in the app's language. The system's own words ("The data couldn't be read because it isn't in the correct
/// format.") go to the log.
enum StoredDataText {
    static var unreadable: String { String(localized: "Det som var sparat här gick inte att läsa.") }
    static var unsaved: String { String(localized: "Det gick inte att spara. Försök igen.") }
}
