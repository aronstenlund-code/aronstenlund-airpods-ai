import Foundation
import Testing
@testable import Lumen

/// 1.1 nästa, point 70: a text written or pasted in the Säg field is never longer than the server takes (`/drill`:
/// 40 000 characters, 150 parts, 1 500 characters in a part). It is cut in the field, and the field says so.
@MainActor
@Suite struct P70LongTextTests {
    private func rows(_ text: String) throws -> [[String: Any]] {
        let drill = Drill.text(title: "Text", summary: DrillSummary(subject: "", grade: "", covers: ""), parts: SaidText.items(text))
        #expect(drill.textLines == SaidText.parts(text), "a divided line is still one line")
        return try #require(DrillCloudClient.saveBody(drill)["items"] as? [[String: Any]])
    }

    /// What the server would say no to, or cut without a word.
    private func refusals(_ rows: [[String: Any]]) -> [String] {
        let texts = rows.compactMap { $0["text"] as? String }
        var out: [String] = []
        if texts.count > 150 { out.append("\(texts.count) parts") }
        if let long = texts.map(\.utf16.count).max(), long > 1500 { out.append("a part of \(long)") }
        let all = texts.reduce(0) { $0 + $1.utf16.count }
        if all > 40_000 { out.append("\(all) characters") }
        return out
    }

    @Test func fortyThousandAndOneCharactersInTheFieldSayTheSameAsAFile() throws {
        let sentence = "Växterna tar upp koldioxid genom små hål i bladen. "
        let page = String(String(repeating: sentence, count: 20).dropLast()) + "\n"
        let long = String(String(repeating: page, count: 50).prefix(40_001))
        #expect(long.count == 40_001)
        let after = SayFieldCut.after(long, cut: nil)
        #expect(after.text == String(long.prefix(40_000)))
        #expect(after.cut?.line == SayText.cutLine)
        let kept = try #require(after.text)
        let sent = try rows(kept)
        #expect(refusals(sent) == [])
        // The field's own change to the cut text keeps the line; the next edit that fits takes it away.
        let settled = SayFieldCut.after(kept, cut: after.cut)
        #expect(settled.text == nil && settled.cut == after.cut)
        #expect(SayFieldCut.after("Kort.", cut: after.cut) == SayFieldCut.After(text: nil, cut: nil))
    }

    @Test func aTextThatFitsIsLeftAlone() {
        for text in ["", "Fotosyntes", String(repeating: "a", count: 40_000), "En\r\n\r\nTvå\n---\nTre\n"] {
            #expect(SaidText.fitted(text) == SaidText.Fitted(text: text, cut: nil))
        }
    }

    /// The server counts as JavaScript does: an emoji is two or more.
    @Test func emojiAreCountedAsTheServerCountsThem() {
        let fitted = SaidText.fitted("a" + String(repeating: "👩‍🔬", count: 10_000))
        #expect(fitted.cut == .length && fitted.text.utf16.count <= 40_000 && fitted.text.utf16.count > 39_990)
        #expect(fitted.text.hasSuffix("👩‍🔬"), "never cut inside a character")
    }

    /// A paragraph on one line can be longer than a part: before, the server read its first 1 500 characters only.
    @Test func aLongParagraphIsReadToItsEnd() throws {
        let long = (1...60).map { "Mening nummer \($0) handlar om hur växter gör socker av ljus." }.joined(separator: " ")
        #expect(long.utf16.count > 3_000)
        let text = "Fotosyntes\n" + long + "\nSlut."
        let sent = try rows(text)
        #expect(refusals(sent) == [])
        #expect(sent.count > 4)
        #expect(sent.compactMap { $0["text"] as? String }.joined(separator: " ") == "Fotosyntes " + long + " Slut.")
        let goesOn: [Bool] = sent.map { ($0["continues"] as? Bool) == true }
        let expected: [Bool] = [false, false] + Array(repeating: true, count: max(0, sent.count - 3)) + [false]
        #expect(goesOn == expected)
        #expect(sent.dropFirst().dropLast().allSatisfy { ($0["text"] as? String)?.hasSuffix(".") == true }, "divided between sentences")
        // Without sentences at a space, and without spaces anywhere.
        #expect(SaidText.pieces(String(repeating: "ord ", count: 1_000).trimmingCharacters(in: .whitespaces)).allSatisfy { $0.utf16.count <= 1500 && $0.hasSuffix("ord") })
        #expect(SaidText.pieces(String(repeating: "a", count: 3_100)).map(\.count) == [1500, 1500, 100])
        #expect(SaidText.pieces("Kort.") == ["Kort."])
    }

    @Test func moreLinesThanTheServerTakesAreCutAndSaid() throws {
        let words = (1...151).map { "ord \($0) – word \($0)" }
        #expect(SaidText.fitted(words.prefix(150).joined(separator: "\n\n")).cut == nil)
        let after = SayFieldCut.after(words.joined(separator: "\n"), cut: nil)
        #expect(after.text == words.prefix(150).joined(separator: "\n"))
        #expect(after.cut?.line == SayText.cutLinesLine(150))
        let kept = try #require(after.text)
        let sent = try rows(kept)
        #expect(refusals(sent) == [])
        #expect(SayText.cutLinesLine(150) == "Texten har för många rader. EarMind tar med de första 150.")
        #expect(String(format: AppLanguage.en.bundle.localizedString(forKey: "Texten har för många rader. EarMind tar med de första %lld.", value: "(missing)", table: nil), 150)
                == "The text has too many lines. EarMind keeps the first 150.")
    }
}
