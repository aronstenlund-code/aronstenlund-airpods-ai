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
        #expect(SaidText.fitted(SayShare.fieldText(SharedToSay(id: UUID(), text: long))).cut == .length) // point 75: said
    }

    /// T78 (Toby): Kolla texten's "Spela i AirPods" plays the page, not the text that stood in the field before it.
    @Test func aPhotographedPageIsPlayedAloneUnlessAnUnplayedTextWouldBeLost() {
        #expect(SayShare.textToPlay(field: " ", page: "Sidan", recent: []) == "Sidan")
        // The field's text has been played: it is under Senaste, and the page is heard from its start.
        #expect(SayShare.textToPlay(field: "Gammal text", page: "Sidan", recent: ["Gammal  text\n"]) == "Sidan")
        // A text that was written but never played is kept, with the page after it.
        #expect(SayShare.textToPlay(field: "Bara skriven", page: "Sidan", recent: ["Gammal text"]) == "Bara skriven\nSidan")
        // The same page again is not said twice.
        #expect(SayShare.textToPlay(field: "Sidan", page: "Sidan", recent: []) == "Sidan")
        let long = String(repeating: "a", count: SaidText.maxChars)
        #expect(SaidText.fitted(SayShare.textToPlay(field: "Skriven", page: long, recent: [])).cut == .length) // point 75: said
    }

    /// Ke111 §16 (Kelly): the row "Din förra text ligger i Senaste · Ångra" when the page took a played text's place.
    @Test func aPageThatTookAPlayedTextsPlaceSaysWhereThatTextIs() {
        let row = SayShare.replacedByPage(field: "Gammal text", page: "Sidan", recent: ["Gammal text"])
        #expect(row == SayShare.Replaced(earlier: "Gammal text", isInRecent: true))
        #expect(row.flatMap { SayShare.rowSeconds($0) } == 10) // Kelly §19.10
        // The page came after a text that was only written, or into an empty field: nothing was replaced.
        #expect(SayShare.replacedByPage(field: "Bara skriven", page: "Sidan", recent: ["Gammal text"]) == nil)
        #expect(SayShare.replacedByPage(field: "", page: "Sidan", recent: []) == nil)
    }

    /// Ke111 §16 (Toby's T78): with an empty field "Fil eller länk" is the way to a file, a link and pictures.
    @Test func fileOrLinkIsARowUnderTheEmptyField() {
        #expect(SayStart.showsMaterialRow(isEmpty: true, plays: false, bandShown: false))
        #expect(!SayStart.showsMaterialRow(isEmpty: false, plays: false, bandShown: false)) // then they are under Ändra
        #expect(!SayStart.showsMaterialRow(isEmpty: true, plays: true, bandShown: false))
        #expect(!SayStart.showsMaterialRow(isEmpty: true, plays: false, bandShown: true))
        #expect(SayStartText.fileOrLinkLine == "Pdf, Word, bilder eller en webbsida.") // D357: "Fler sätt" without clips
    }

    @Test func aTextThatWasReplacedIsKeptForUndo() {
        // An empty field: nothing was replaced, and nothing is said.
        #expect(SayShare.replaced(earlier: " \n", by: "Ny text", recent: []) == nil)
        // The same text shared again.
        #expect(SayShare.replaced(earlier: "Ny  text", by: "Ny text\n", recent: []) == nil)
        // A text that has been played is under Senaste: the row says so, for six seconds.
        let played = SayShare.replaced(earlier: "Glosor vecka 12", by: "Ny text", recent: ["Fotosyntesen", "Glosor  vecka 12\n"])
        #expect(played == SayShare.Replaced(earlier: "Glosor vecka 12", isInRecent: true))
        #expect(played.flatMap(SayShare.rowSeconds) == 10)
        #expect(SayShareText.replaced(inRecent: true) == "Din förra text ligger i Senaste")
        // A text that was written but never played is nowhere else: the row does not say Senaste, and it stays.
        let written = SayShare.replaced(earlier: "Mina egna rader", by: "Ny text", recent: ["Fotosyntesen"])
        #expect(written == SayShare.Replaced(earlier: "Mina egna rader", isInRecent: false))
        #expect(written.flatMap(SayShare.rowSeconds) == nil)
        #expect(SayShareText.replaced(inRecent: false) == "Delningen ersatte din förra text")
    }
}
