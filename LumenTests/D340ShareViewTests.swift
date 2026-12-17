import Foundation
import Testing
@testable import Lumen

/// D340 (Kelly's dela-till-earmind.md part 3): what the Säg field does with a share.
@MainActor
@Suite struct D340ShareViewTests {
    @Test func theFieldTakesAShareOnlyOnStartWithNothingOverIt() {
        #expect(SayShare.takesNow(waits: true, startIsShown: true, somethingIsOver: false, busy: false))
        #expect(!SayShare.takesNow(waits: false, startIsShown: true, somethingIsOver: false, busy: false))
        // An exam's player or a sheet is over Start, or an exam's page is open: the share waits.
        #expect(!SayShare.takesNow(waits: true, startIsShown: true, somethingIsOver: true, busy: false))
        #expect(!SayShare.takesNow(waits: true, startIsShown: false, somethingIsOver: false, busy: false))
        // The field is making sound or reading a file.
        #expect(!SayShare.takesNow(waits: true, startIsShown: true, somethingIsOver: false, busy: true))
    }

    @Test func theSharedTextIsWhatStandsInTheField() {
        #expect(SayShare.fieldText(SharedToSay(id: UUID(), text: "  Fotosyntesen\n")) == "Fotosyntesen")
        #expect(SayShare.fieldText(SharedToSay(id: UUID(), link: "https://example.com/sida")) == "") // the page is read into it
        let long = String(repeating: "a", count: SaidText.maxChars + 10)
        #expect(SayShare.fieldText(SharedToSay(id: UUID(), text: long)).count == SaidText.maxChars)
    }

    @Test func aTextThatWasReplacedIsKeptForUndo() {
        // An empty field: nothing was replaced, and nothing is said.
        #expect(SayShare.replaced(earlier: " \n", by: "Ny text", recent: []) == nil)
        // The same text shared again.
        #expect(SayShare.replaced(earlier: "Ny  text", by: "Ny text\n", recent: []) == nil)
        // A text that has been played is under Senaste: the row says so, for six seconds.
        let played = SayShare.replaced(earlier: "Glosor vecka 12", by: "Ny text", recent: ["Fotosyntesen", "Glosor  vecka 12\n"])
        #expect(played == SayShare.Replaced(earlier: "Glosor vecka 12", isInRecent: true))
        #expect(played.flatMap(SayShare.rowSeconds) == 6)
        #expect(SayShareText.replaced(inRecent: true) == "Din förra text ligger i Senaste")
        // A text that was written but never played is nowhere else: the row does not say Senaste, and it stays.
        let written = SayShare.replaced(earlier: "Mina egna rader", by: "Ny text", recent: ["Fotosyntesen"])
        #expect(written == SayShare.Replaced(earlier: "Mina egna rader", isInRecent: false))
        #expect(written.flatMap(SayShare.rowSeconds) == nil)
        #expect(SayShareText.replaced(inRecent: false) == "Delningen ersatte din förra text")
    }
}
