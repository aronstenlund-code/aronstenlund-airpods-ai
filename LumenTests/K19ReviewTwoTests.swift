import Foundation
import Testing
@testable import Lumen

/// Kelly's review 2 of 1.1 (`docs/design/genomgang-1-1.md` §19, points 2–8 and 10): words and rules of the views.
@MainActor
@Suite struct K19ReviewTwoTests {
    private func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }

    /// §19.2: the band's row is not "Lägg till fler" (the same words as "Fler sätt" for another thing).
    @Test func theBandAddsAnotherText() {
        #expect(SayStartText.addMore == "Lägg till en text till")
        #expect(en("Lägg till en text till") == "Add another text")
    }

    /// §19.3: a capsule under Senaste is the text's title, at most about 18 characters, cut at a word.
    @Test func senasteShowsTheTitle() {
        #expect(SayText.title("Fotosyntesen. Växter gör socker och syre") == "Fotosyntesen")
        #expect(SayText.title("Fotosyntes: koldioxid och vatten blir socker") == "Fotosyntes")
        #expect(SayText.title("HISTORIA – 1880–1918\nNationalism = stark kärlek") == "Historia…")
        #expect(SayText.title("Glosor v. 47") == "Glosor v. 47")
        #expect(SayText.title("\n  Vad är en cell?\nEn cell är") == "Vad är en cell?")
        #expect(SayText.title("Kapitel 3.") == "Kapitel 3")
        #expect(SayText.title("En enda lång rad som inte får plats i en kapsel") == "En enda lång rad…")
        #expect(SayText.title("Donaudampfschiffahrtsgesellschaft") == "Donaudampfschiffa…")
        #expect(SayText.title("NO") == "NO") // too short to be a heading in capitals
        #expect(SayText.title("") == "")
        for text in ["Fotosyntesen. Växter gör socker", "HISTORIA – 1880–1918", "En enda lång rad som inte får plats"] {
            #expect(SayText.title(text).count <= SayText.titleLength)
        }
    }

    /// §19.6: "Mer" in Uppspelning is folded, unless a style is already written.
    @Test func moreIsFoldedUntilAStyleIsWritten() {
        #expect(!SayStart.moreStartsOpen(style: ""))
        #expect(!SayStart.moreStartsOpen(style: "  "))
        #expect(SayStart.moreStartsOpen(style: "Lugn"))
    }

    /// §19.7: two questions in the summary, the rest counted.
    @Test func theSummaryListsTwo() {
        #expect(PracticeSummarySheet.listed == 2)
        #expect(PracticeSummaryText.more(1) == "+1 till")
        #expect(en("+%lld till") == "+%lld more")
    }

    /// §19.8: the field is one row while something plays and nothing is in it.
    @Test func theFieldFoldsWhileSomethingPlays() {
        #expect(SayStart.foldsField(plays: true, isEmpty: true, opened: false, writing: false, saysSomething: false))
        #expect(!SayStart.foldsField(plays: false, isEmpty: true, opened: false, writing: false, saysSomething: false))
        #expect(!SayStart.foldsField(plays: true, isEmpty: false, opened: false, writing: false, saysSomething: false))
        #expect(!SayStart.foldsField(plays: true, isEmpty: true, opened: true, writing: false, saysSomething: false))
        #expect(!SayStart.foldsField(plays: true, isEmpty: true, opened: false, writing: true, saysSomething: false))
        #expect(!SayStart.foldsField(plays: true, isEmpty: true, opened: false, writing: false, saysSomething: true))
        #expect(SayStartText.putInNew == "Lägg in något nytt")
        #expect(en("Lägg in något nytt") == "Add something new")
    }

    /// §19.5: the round is said only when the text repeats.
    @Test func theRoundOnlyWhenItRepeats() {
        #expect(PlayerLook.place(clip: nil, lap: nil, sentence: 1, count: 2) == SayStartText.sentence(2, of: 2))
        #expect(PlayerLook.cardLine(clip: nil, sentence: 1, count: 2, lap: nil, timeLeft: "0:20 kvar", phoneVoice: false, paused: false)
            .contains("Varv") == false)
    }

    /// §19.10: the row about the earlier text stands ten seconds.
    @Test func theUndoRowStandsTenSeconds() {
        #expect(SayShare.rowSecondsInRecent == 10)
    }
}

/// D357 (Kelly §19.1): one row "Fler sätt" under the empty field instead of Spela in, Bifoga en video and Fil eller länk.
@MainActor
@Suite struct D357MoreWaysTests {
    private func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }

    @Test func theRowAndItsLine() {
        #expect(SayStartText.moreWays == "Fler sätt")
        #expect(SayStartText.moreWaysLine(clips: true) == "Fil, länk, inspelning eller video.")
        #expect(SayStartText.moreWaysLine(clips: false) == SayStartText.fileOrLinkLine)
        #expect(en("Fler sätt") == "More ways")
        #expect(en("Fil, länk, inspelning eller video.") == "File, link, recording or video.")
    }

    @Test func theMenuHasTheRecordingAndTheVideo() {
        #expect(SayStart.rows(isEmpty: true, plays: false, bandShown: false, offered: SayStart.choices(clips: true)) == [.record, .video])
        #expect(SayStart.showsMaterialRow(isEmpty: true, plays: false, bandShown: false))
    }
}
