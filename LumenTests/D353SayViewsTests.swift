import Foundation
import Testing
@testable import Lumen

/// D353 (Angela Fable's part, Kelly `dela-till-earmind.md` §5 and §7): the words of the row about the server and of
/// an unplayed text under Senaste. (The core's `keepUnplayed` is tested in D353OscarFixesTests.)
@MainActor
@Suite struct D353SayViewsTests {
    @Test func theWordsAreKellys() {
        #expect(SayShareText.linkIsReadByServer == "Länken läses av EarMinds server.")
        #expect(SayShareText.documentIsReadByServer == "Dokumentet läses av EarMinds server och sparas inte.")
        #expect(SayShareText.notPlayedYet("Fotosyntesen") == "Fotosyntesen, inte spelad än")
        #expect(SayShareText.serverRowSeconds == 6)
    }

    @Test func spacesAndLineBreaksDoNotMakeTwoTexts() {
        #expect(SayShare.sameWords("Fotosyntes\n\nVäxter  gör socker.", "Fotosyntes Växter gör socker."))
        #expect(!SayShare.sameWords("Fotosyntes", "Fotosyntesen"))
    }
}
