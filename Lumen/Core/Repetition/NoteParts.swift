import Foundation

// A171 (D276, Kelly Ke98 §3): a text in Säg i AirPods as parts ("stycken") one can jump between. A said text is
// read line by line (`SaidText.parts`: every non-empty line is one piece of sound), so a part is a run of those
// lines. The list under the card, the player and the lock screen (A172) all use this one split.

/// One part of a text: some of its lines, in order.
struct NotePart: Equatable, Identifiable, Sendable {
    /// Its place among the parts, from 0.
    var id: Int
    /// Its lines among the text's non-empty lines (`SaidText.parts`), which are the pieces the player reads.
    var lines: Range<Int>
    /// Its heading (a short first line without a full stop), if it has one.
    var heading: String?
    /// Its lines as they stand in the text.
    var text: String

    /// What the list shows in bold: the heading, else the first words.
    var title: String { NoteParts.firstWords(heading ?? text, max: 40) }
    /// The grey line under it: the first words of what follows the heading (nothing when the title says it all).
    var preview: String {
        guard heading != nil else { return "" }
        let rest = text.components(separatedBy: "\n").dropFirst().joined(separator: " ")
        return NoteParts.firstWords(rest, max: 60)
    }
    /// The characters that are read.
    var chars: Int { text.components(separatedBy: "\n").reduce(0) { $0 + $1.count } }
}

enum NoteParts {
    /// A part longer than this is divided where a line ends (Ke98: about 600 characters).
    static let longest = 600
    /// A heading is at most this long.
    static let longestHeading = 60
    /// About how many characters the voice reads in a second at the normal speed.
    static let charsPerSecond = 14.0

    /// The text's parts: a blank line or a heading begins a new one, and a list stays with the line before it. A
    /// text without blank lines has one part per line. A part that has grown too long is divided where a line ends.
    static func split(_ text: String) -> [NotePart] {
        // The lines that are read, each with whether a blank line stood before it.
        var lines: [(text: String, afterBlank: Bool)] = []
        var blank = false
        var hasBlank = false
        for raw in text.components(separatedBy: .newlines) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || SaidText.isRule(line) { // a rule ("---") parts the text as a blank line does
                if !lines.isEmpty { blank = true }
                continue
            }
            if blank { hasBlank = true }
            lines.append((line, blank))
            blank = false
        }
        guard !lines.isEmpty else { return [] }

        var groups: [[Int]] = []
        if hasBlank {
            // Blocks between blank lines. A marked heading inside a block begins a new one.
            var blocks: [[Int]] = []
            for (i, line) in lines.enumerated() {
                if blocks.isEmpty || line.afterBlank || isMarkedHeading(line.text) { blocks.append([i]) } else { blocks[blocks.count - 1].append(i) }
            }
            var headingOpen = false // the last group is only a heading so far: the next block belongs to it
            for block in blocks {
                let onlyList = block.allSatisfy { isListItem(lines[$0].text) }
                if !groups.isEmpty, headingOpen || onlyList {
                    groups[groups.count - 1].append(contentsOf: block) // under its heading; a list stays with the line before
                } else {
                    groups.append(block)
                }
                headingOpen = block.count == 1 && looksLikeHeading(lines[block[0]].text)
            }
        } else {
            // No blank lines anywhere: every line is a paragraph. A list stays with the line before it, the line
            // after a marked heading stays with the heading, and a sentence that goes on over the line's end (a
            // text pasted from a page, K125 S5 and S6) is one paragraph.
            var headingOpen = false
            for (i, line) in lines.enumerated() {
                let marked = isMarkedHeading(line.text)
                let goesOn = i > 0 && continues(lines[i - 1].text, line.text)
                if groups.isEmpty || marked || !(headingOpen || goesOn || isListItem(line.text)) {
                    groups.append([i])
                } else {
                    groups[groups.count - 1].append(i)
                }
                headingOpen = marked
            }
        }

        // Too long: divided where a line ends, never inside a line (a line is one piece of sound).
        var divided: [[Int]] = []
        for group in groups {
            var current: [Int] = []
            var count = 0
            for i in group {
                let n = lines[i].text.count
                if !current.isEmpty, count + n > longest, !isListItem(lines[i].text) {
                    divided.append(current)
                    current = []
                    count = 0
                }
                current.append(i)
                count += n
            }
            if !current.isEmpty { divided.append(current) }
        }

        return divided.enumerated().map { index, group in
            let first = lines[group[0]].text
            let heading = group.count > 1 && isHeading(first, before: lines[group[1]].text) ? cleanHeading(first) : nil
            return NotePart(id: index, lines: group[0]..<(group[group.count - 1] + 1), heading: heading,
                            text: group.map { lines[$0].text }.joined(separator: "\n"))
        }
    }

    /// The parts of a text that is kept line by line, from where each part begins (`Drill.noteStarts`). Nil when
    /// the beginnings do not fit the lines (a text from before, or one the server has changed).
    static func parts(lines: [String], starts: [Int]?) -> [NotePart]? {
        guard let starts, !lines.isEmpty, starts.first == 0, starts == starts.sorted(), Set(starts).count == starts.count,
              let last = starts.last, last < lines.count else { return nil }
        return starts.enumerated().map { index, start in
            let end = index + 1 < starts.count ? starts[index + 1] : lines.count
            let group = Array(lines[start..<end])
            let heading = group.count > 1 && isHeading(group[0], before: group[1]) ? cleanHeading(group[0]) : nil
            return NotePart(id: index, lines: start..<end, heading: heading, text: group.joined(separator: "\n"))
        }
    }

    /// A heading that says so itself: `# Rubrik`, `Rubrik:` or `RUBRIK`.
    static func isMarkedHeading(_ line: String) -> Bool {
        guard line.count <= longestHeading, !isListItem(line) else { return false }
        if line.hasPrefix("#") || line.last == ":" { return true }
        let letters = line.filter(\.isLetter)
        return letters.count >= 3 && letters == letters.uppercased() && letters != letters.lowercased()
    }

    /// A short line that names what follows: marked, or a few words without a full stop at the end.
    static func looksLikeHeading(_ line: String) -> Bool {
        if isMarkedHeading(line) { return true }
        guard line.count <= longestHeading, !isListItem(line), let last = line.last else { return false }
        return !".!?,;…".contains(last) && line.split(separator: " ").count <= 8
    }

    /// A line that goes on from the one before it: that one does not end a sentence, and this one begins with a
    /// small letter ("Vatten kokar vid" / "hundra grader."). Not a list item, and not after a marked heading.
    static func continues(_ before: String, _ line: String) -> Bool {
        guard let last = before.last, let first = line.first, first.isLowercase else { return false }
        return !".!?:".contains(last) && !isListItem(line) && !isMarkedHeading(before)
    }

    /// The first line of a part names it: marked, or a few words without a full stop that the next line does not
    /// go on from.
    static func isHeading(_ first: String, before next: String) -> Bool {
        isMarkedHeading(first) || (looksLikeHeading(first) && !continues(first, next))
    }

    /// The heading as it is shown: without `#` and without the colon at its end.
    static func cleanHeading(_ line: String) -> String {
        var heading = line.drop { $0 == "#" || $0 == " " }
        if heading.last == ":" { heading = heading.dropLast() }
        return String(heading)
    }

    /// "- x", "• x", "* x", "1. x", "2) x", "a) x".
    static func isListItem(_ line: String) -> Bool {
        guard let first = line.first else { return false }
        if "-•*–·‣◦".contains(first) { return line.dropFirst().first == " " }
        let digits = line.prefix { $0.isNumber }
        if !digits.isEmpty, digits.count <= 3 {
            let rest = line.dropFirst(digits.count)
            return (rest.first == "." || rest.first == ")") && rest.dropFirst().first == " "
        }
        if first.isLetter, line.count > 2 {
            let rest = line.dropFirst()
            return rest.first == ")" && rest.dropFirst().first == " "
        }
        return false
    }

    /// The first words of a text, cut at a word and never longer than `max` (with "…" when cut).
    static func firstWords(_ text: String, max: Int) -> String {
        let one = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard one.count > max else { return one }
        var cut = String(one.prefix(max))
        if let space = cut.lastIndex(of: " "), cut.distance(from: cut.startIndex, to: space) > max / 2 { cut = String(cut[..<space]) }
        return cut.trimmingCharacters(in: .punctuationCharacters.union(.whitespaces)) + "…"
    }

    /// The part a line (a piece the player reads) belongs to; nil when there is no such line.
    static func part(ofLine line: Int, in parts: [NotePart]) -> Int? {
        parts.firstIndex { $0.lines.contains(line) }
    }

    /// About how long the voice takes to read `chars` characters at `tempo`.
    static func seconds(chars: Int, tempo: Double = 1) -> Double {
        Double(chars) / charsPerSecond / max(tempo, 0.5)
    }

    /// The text with one part's lines replaced by `replacement` (its blank lines around it kept), or taken away when
    /// `replacement` is nil. Nil when the text has no such part.
    static func replacing(part index: Int, with replacement: String?, in text: String) -> String? {
        let parts = split(text)
        guard parts.indices.contains(index) else { return nil }
        let wanted = parts[index].lines
        var out: [String] = []
        var seen = 0
        var inserted = false
        for raw in text.components(separatedBy: .newlines) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || SaidText.isRule(line) {
                out.append(raw)
                continue
            }
            if wanted.contains(seen) {
                if !inserted, let replacement {
                    out.append(contentsOf: replacement.components(separatedBy: .newlines))
                }
                inserted = true
            } else {
                out.append(raw)
            }
            seen += 1
        }
        // No more than one blank line in a row where a part was taken away, and none at the ends.
        var tidy: [String] = []
        for line in out {
            let empty = line.trimmingCharacters(in: .whitespaces).isEmpty
            if empty, tidy.last.map({ $0.trimmingCharacters(in: .whitespaces).isEmpty }) ?? true { continue }
            tidy.append(line)
        }
        // Nothing that only divides is left at the ends (a blank line, or a rule that parted what is gone).
        let divides: (String) -> Bool = { $0.trimmingCharacters(in: .whitespaces).isEmpty || SaidText.isRule($0.trimmingCharacters(in: .whitespaces)) }
        while let last = tidy.last, divides(last) { tidy.removeLast() }
        while let first = tidy.first, divides(first) { tidy.removeFirst() }
        return tidy.joined(separator: "\n")
    }
}

/// The words around the parts (Kelly Ke98 §8). Ke111 §11: the word "stycke" does not stand in the views; a part
/// of the text is "del" ("part" in English). (The lock screen and the presses are the core's, and follow.)
enum NoteText {
    static func heading(_ count: Int) -> String { String(localized: "Delar · \(count)") }
    /// "ca 40 s", "ca 2 min".
    static func about(_ seconds: Double) -> String {
        if seconds < 90 {
            let rounded = max(5, Int((seconds / 5).rounded()) * 5)
            return String(localized: "ca \(rounded) s")
        }
        let minutes = max(2, Int((seconds / 60).rounded()))
        return String(localized: "ca \(minutes) min")
    }
    /// The line with the parts: "6 delar · ett varv ca 4 min".
    static func round(parts: Int, seconds: Double) -> String {
        let minutes = max(1, Int((seconds / 60).rounded()))
        return parts == 1 ? String(localized: "1 del · ett varv ca \(minutes) min")
            : String(localized: "\(parts) delar · ett varv ca \(minutes) min")
    }
    /// "Del 2 av 6": the line while a part plays, and VoiceOver's name for a part in the list.
    static func place(_ part: Int, of count: Int) -> String { String(localized: "Del \(part) av \(count)") }
    /// Ke111 §4: the row under "Mer" in the sheet Uppspelning that opens the parts of the text.
    static var partsTitle: String { String(localized: "Delar") }
    static var compressPart: String { String(localized: "Komprimera delen") }
    static var deletePart: String { String(localized: "Ta bort delen") }
    // A172 (Ke98 §3, §5, §7): what the player can do with the parts
    static var repeatPart: String { String(localized: "Upprepa varje del") }
    static var stopRepeat: String { String(localized: "Sluta upprepa") }
    static var repeats: String { String(localized: "Upprepas") }
    /// Said under the card the first time a text of several parts plays.
    /// D335 (Kelly Ke111 §11): the presses step by sentence in every text.
    static var taps: String { String(localized: "Tryck 2 gånger för nästa mening, 3 för förra.") }
    /// D335 (Kelly Ke111 §11): always "Fortsätt där du slutade", wherever the place is (before: "Fortsätt vid stycke
    /// 3"; the word stycke is not said for where one is any more). The stycke is still given, for the callers.
    static func continueAt(_ part: Int) -> String { String(localized: "Fortsätt där du slutade") }
    /// Ke111 §11: the row under Senaste, in the same words.
    static var pickUp: String { String(localized: "Fortsätt där du slutade") }
    static var playFromHere: String { String(localized: "Spelar från den här delen") }
    /// Where the cost stands, while the voice service is out and the phone's own voice reads (D270; Ke98 §4).
    static var phoneVoice: String { String(localized: "Läses med telefonens röst – gratis") }

    // Fota anteckningar
    static var snap: String { String(localized: "Fota anteckningar") }
    static var placeholder: String { String(localized: "Skriv, klistra in eller fota dina anteckningar") }
    static var checkTitle: String { String(localized: "Kolla texten") }
    /// Ke111 §8: the line over the text. (It said "Läst på telefonen." first; the short line says what matters.)
    static var readOnPhone: String { String(localized: "Bilden sparas inte.") }
    /// Ke111 §8: the text button under "Spela i AirPods": the text goes into the field on Start, and nothing plays.
    static var editFirst: String { String(localized: "Ändra texten först") }
    static var another: String { String(localized: "Fota en sida till") }
    static func pages(_ count: Int) -> String { count == 1 ? String(localized: "1 sida") : String(localized: "\(count) sidor") }
    static var nothingFound: String { String(localized: "Ingen text hittades. Fota rakt ovanifrån i bra ljus.") }
    static var again: String { String(localized: "Fota igen") }
    static var reading: String { String(localized: "Läser texten på telefonen …") }
    /// Kelly (review of A171): the dots mark whole lines, so the words say lines.
    static var uncertainHint: String { String(localized: "Prickade rader var svåra att läsa.") }
}
