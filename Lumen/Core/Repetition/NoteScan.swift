import CoreGraphics
import Foundation
import UIKit
import Vision

// A171 (D276, Kelly Ke98 §2): "Fota anteckningar". The text of a photographed page is read on the phone with
// Apple's own text recognition. The photo never leaves the phone and is not saved; nothing is sent and nothing is
// counted. What the phone was unsure of is marked, so the user knows where to look before listening.

/// One line as the phone read it on a page.
struct ScannedLine: Equatable, Sendable {
    var text: String
    /// How sure the phone was, 0…1.
    var confidence: Double
    /// Where it stood on the page, as parts of the page (0…1) with the top at 0.
    var box: CGRect
}

/// A page's text put together into paragraphs, with the stretches the phone was unsure of.
struct ScannedText: Equatable, Sendable {
    var text: String
    /// Unsure stretches, as a text view counts them (UTF-16 places).
    var uncertain: [NSRange]

    static let none = ScannedText(text: "", uncertain: [])
    var isEmpty: Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}

enum NoteScan {
    /// Below this the phone was unsure of a line.
    static let unsure = 0.5
    /// Fewer characters than this on a page is not a page of notes (a blurry or dark photo).
    static let fewest = 8

    /// The lines of a page as paragraphs: lines that stand close under each other are one paragraph (joined with a
    /// space, a word divided at the end of a line put together again), a wider gap is a blank line, and every item of
    /// a list keeps its own line.
    static func text(from lines: [ScannedLine]) -> ScannedText {
        let sorted = lines.filter { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }
            .sorted { abs($0.box.minY - $1.box.minY) > 0.004 ? $0.box.minY < $1.box.minY : $0.box.minX < $1.box.minX }
        guard !sorted.isEmpty else { return .none }
        let heights = sorted.map { Double($0.box.height) }.sorted()
        let lineHeight = max(heights[heights.count / 2], 0.001)

        var out = ""
        var uncertain: [NSRange] = []
        var previous: ScannedLine?
        for line in sorted {
            let piece = line.text.trimmingCharacters(in: .whitespaces)
            if let previous {
                let before = previous.text.trimmingCharacters(in: .whitespaces)
                let gap = Double(line.box.minY - previous.box.maxY)
                // A short line without a full stop above a wider one names what follows: a heading on its own line.
                let heading = NoteParts.isMarkedHeading(before)
                    || (NoteParts.looksLikeHeading(before) && previous.box.width < line.box.width * 0.6)
                if gap > lineHeight * 0.7 {
                    out += "\n\n"
                } else if heading || NoteParts.isListItem(piece) {
                    out += "\n"
                } else if out.hasSuffix("-"), let first = piece.first, first.isLowercase, out.dropLast().last?.isLetter == true {
                    out.removeLast() // "koldi-" + "oxid": one word again
                } else {
                    out += " "
                }
            }
            let start = (out as NSString).length
            out += piece
            if line.confidence < unsure { uncertain.append(NSRange(location: start, length: (piece as NSString).length)) }
            previous = line
        }
        return ScannedText(text: out, uncertain: uncertain)
    }

    /// Several pages after each other, a blank line between them.
    static func joined(_ pages: [ScannedText]) -> ScannedText {
        var out = ""
        var uncertain: [NSRange] = []
        for page in pages where !page.isEmpty {
            if !out.isEmpty { out += "\n\n" }
            let offset = (out as NSString).length
            out += page.text
            uncertain += page.uncertain.map { NSRange(location: $0.location + offset, length: $0.length) }
        }
        return ScannedText(text: out, uncertain: uncertain)
    }

    /// Reads the pages on the phone, one after the other, and puts their text after `before`. Gives the text and how
    /// many pages had any; nil when the sheet was closed meanwhile (a scan can have forty pages).
    static func read(_ pages: [Data], after before: ScannedText, with reader: any NoteReading) async -> (text: ScannedText, pages: Int)? {
        var texts = [before]
        for page in pages {
            if Task.isCancelled { return nil }
            let one = text(from: await reader.lines(of: page))
            if found(one) { texts.append(one) }
        }
        if Task.isCancelled { return nil }
        return (text: joined(texts), pages: texts.count - 1)
    }

    /// A page with too little on it counts as nothing found.
    static func found(_ page: ScannedText) -> Bool {
        page.text.filter { !$0.isWhitespace }.count >= fewest
    }
}

/// Reads the lines of a photographed page. Behind a protocol so the tests and the pictures need no camera.
protocol NoteReading: Sendable {
    func lines(of page: Data) async -> [ScannedLine]
}

/// Apple's text recognition, on the phone (Swedish and English). The photo is drawn upright first and is gone when
/// the function returns.
struct VisionNoteReader: NoteReading {
    func lines(of page: Data) async -> [ScannedLine] {
        guard let image = UIImage(data: page)?.cgImage else { return [] }
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = [Locale.Language(identifier: "sv-SE"), Locale.Language(identifier: "en-US")]
        guard let observations = try? await request.perform(on: image) else { return [] }
        return observations.compactMap { observation in
            guard let best = observation.topCandidates(1).first else { return nil }
            let box = observation.boundingBox.cgRect // parts of the page, with the bottom at 0
            return ScannedLine(text: best.string, confidence: Double(best.confidence),
                               box: CGRect(x: box.minX, y: 1 - box.maxY, width: box.width, height: box.height))
        }
    }
}

#if LUMEN_TESTMODE
/// The tests and the pictures: a page that is always read the same, without a camera (`-NoteScanMock 1`).
struct PretendNoteReader: NoteReading {
    static func isRequested(_ arguments: [String] = ProcessInfo.processInfo.arguments) -> Bool {
        guard let at = arguments.firstIndex(of: "-NoteScanMock"), arguments.indices.contains(at + 1) else { return false }
        return arguments[at + 1] != "0"
    }

    static let page: [ScannedLine] = [
        ScannedLine(text: "Fotosyntesen", confidence: 0.98, box: CGRect(x: 0.1, y: 0.10, width: 0.4, height: 0.03)),
        ScannedLine(text: "Växter gör socker och syre av koldi-", confidence: 0.95, box: CGRect(x: 0.1, y: 0.14, width: 0.8, height: 0.03)),
        ScannedLine(text: "oxid, vatten och ljus.", confidence: 0.41, box: CGRect(x: 0.1, y: 0.175, width: 0.5, height: 0.03)),
        ScannedLine(text: "Cellandningen", confidence: 0.97, box: CGRect(x: 0.1, y: 0.26, width: 0.4, height: 0.03)),
        ScannedLine(text: "Sockret bryts ner i mitokondrierna.", confidence: 0.93, box: CGRect(x: 0.1, y: 0.30, width: 0.8, height: 0.03)),
        ScannedLine(text: "- ger energi (ATP)", confidence: 0.9, box: CGRect(x: 0.12, y: 0.335, width: 0.5, height: 0.03)),
        ScannedLine(text: "- koldioxid och vatten blir kvar", confidence: 0.9, box: CGRect(x: 0.12, y: 0.37, width: 0.6, height: 0.03)),
    ]

    func lines(of page: Data) async -> [ScannedLine] { Self.page }
}
#endif
