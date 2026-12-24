import Foundation

/// D340 (Kelly's `docs/design/dela-till-earmind.md`, part 3): what the Säg field on Start does with what was shared
/// to EarMind ("Spela i EarMind" in the share sheet). The share itself, and that it waits, is the core's
/// (`RepetitionModel.sharedWaits`, `takeShared()`); here are the field's rules, tested without views.
///
/// Nothing plays by itself: playing costs credits, so the pupil presses Spela. The shared text stands in the field
/// with the one button under it.
/// D366 (Fable's words): the line on the Säg card when a share could not be read.
enum ShareFailText {
    static var line: String { String(localized: "Det du delade gick inte att läsa. Dela det igen, eller klistra in texten.") }
}

enum SayShare {
    /// Toby (T80): why the field does not take the share yet, for the log. Plain words, not shown to anyone.
    static func waitReason(startIsShown: Bool, startIsCovered: Bool, somethingIsOver: Bool, busy: Bool) -> String {
        var why: [String] = []
        if !startIsShown { why.append("field not shown") }
        if startIsCovered { why.append("an exam or school over Start") }
        if somethingIsOver { why.append("a sheet over the app, or the app not in front") }
        if busy { why.append("busy") }
        return why.isEmpty ? "nothing" : why.joined(separator: ", ")
    }

    /// The field takes a share only when the pupil is on Start with nothing over it. Nothing comes up in the middle
    /// of an exam, over a sheet, or while the field is busy with something else; the share waits meanwhile.
    static func takesNow(waits: Bool, startIsShown: Bool, somethingIsOver: Bool, busy: Bool) -> Bool {
        waits && startIsShown && !somethingIsOver && !busy
    }

    /// What stands in the field before a link, files or pages have been read: the shared text, or nothing. Never
    /// more than the field holds.
    static func fieldText(_ shared: SharedToSay) -> String {
        String((shared.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).prefix(SaidText.maxChars))
    }

    /// A text that a share replaced. It is kept so that one press on Ångra gives it back.
    struct Replaced: Equatable, Sendable {
        var earlier: String
        /// The earlier text is one of those under Senaste (it has been played), so it is not lost.
        var isInRecent: Bool
        /// D353 (Kelly §7): the earlier text was never played and is kept under Senaste with a dot; Ångra takes it
        /// out again.
        var keptID: UUID? = nil
    }

    /// The shared text replaces what stood in the field. Nothing is said when the field was empty, or held the very
    /// text that was shared.
    static func replaced(earlier: String, by shared: String, recent: [String]) -> Replaced? {
        let words = Self.words(earlier)
        guard !words.isEmpty, words != Self.words(shared) else { return nil }
        return Replaced(earlier: earlier, isInRecent: recent.contains { Self.words($0) == words })
    }

    /// T78 (Toby): "Spela i AirPods" in Kolla texten plays the page that was photographed. A text that stood in the
    /// field and has been played is under Senaste, so the page takes its place and is heard from its start. A text
    /// that was written but never played is nowhere else: it is kept, and the page comes after it, as before.
    static func textToPlay(field: String, page: String, recent: [String]) -> String {
        guard let earlier = replaced(earlier: field, by: page, recent: recent) else {
            return String(page.prefix(SaidText.maxChars))
        }
        return String((earlier.isInRecent ? page : field + "\n" + page).prefix(SaidText.maxChars))
    }

    /// Ke111 §16 (Kelly): when the page took the place of a text that has been played, the row says where that text
    /// is ("Din förra text ligger i Senaste · Ångra"), as after a share. Nil when nothing was replaced.
    static func replacedByPage(field: String, page: String, recent: [String]) -> Replaced? {
        guard let earlier = replaced(earlier: field, by: page, recent: recent), earlier.isInRecent else { return nil }
        return earlier
    }

    /// How long the row about the earlier text stands. Ten seconds when the text is under Senaste (Kelly §19.10: it
    /// is the only Ångra, and six was short). When it is not (it was written but never played), Ångra is the only
    /// way back to it: the row then stands until the pupil writes in the field or plays.
    static let rowSecondsInRecent = 10.0
    static func rowSeconds(_ replaced: Replaced) -> Double? { replaced.isInRecent ? rowSecondsInRecent : nil }

    /// D353: two texts with the same words.
    static func sameWords(_ a: String, _ b: String) -> Bool { words(a) == words(b) }

    /// A text as its words, so that spaces and line breaks do not make two of the same text.
    private static func words(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}

/// Kelly's words (`dela-till-earmind.md` part 3).
enum SayShareText {
    /// Said by VoiceOver when the shared text is in the field (the focus is on Spela i AirPods).
    static var inField: String { String(localized: "Texten från delningen ligger i fältet.") }
    /// The row under the field. The second line is for a text that was never played, so it is not under Senaste.
    static func replaced(inRecent: Bool) -> String {
        inRecent ? String(localized: "Din förra text ligger i Senaste") : String(localized: "Delningen ersatte din förra text")
    }
    /// D353 (Kelly §5): the row under the field when the server reads what was put there, a link or a Word document.
    static var linkIsReadByServer: String { String(localized: "Länken läses av EarMinds server.") }
    static var documentIsReadByServer: String { String(localized: "Dokumentet läses av EarMinds server och sparas inte.") }
    /// D353 (Kelly §7): VoiceOver on a capsule under Senaste whose text has not been played.
    static func notPlayedYet(_ name: String) -> String { String(localized: "\(name), inte spelad än") }
    /// How long the row about the server stands while Start is in front (as the row about Senaste).
    static let serverRowSeconds = 6.0
}
