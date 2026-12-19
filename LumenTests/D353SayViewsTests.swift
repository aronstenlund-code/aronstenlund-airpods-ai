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

/// Toby (T80, fynd 1): the log line says why the field waits with a share.
@Suite struct T80ShareWaitTests {
    @Test func theLogSaysWhyTheFieldWaits() {
        #expect(SayShare.waitReason(startIsShown: true, startIsCovered: false, somethingIsOver: false, busy: false) == "nothing")
        #expect(SayShare.waitReason(startIsShown: false, startIsCovered: true, somethingIsOver: true, busy: true)
                == "field not shown, an exam or school over Start, a sheet over the app, or the app not in front, busy")
    }
}
