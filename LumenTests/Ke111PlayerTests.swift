import Foundation
import Testing
import UIKit
@testable import Lumen

/// Ke111 §5–§6 (D335, Kelly's review `docs/design/genomgang-1-1.md`): the one player for every text that is read
/// aloud. What it says and where its line stands is decided in `PlayerLook`, tested here without views or sound.
@MainActor
@Suite struct Ke111PlayerTests {
    // MARK: The state under the title

    @Test func theStateIsOneOfFewWords() {
        #expect(PlayerLook.state(atEnd: false, paused: false, waiting: false, soundIsNotComing: false) == .playing)
        #expect(PlayerLook.state(atEnd: false, paused: true, waiting: false, soundIsNotComing: false) == .paused)
        #expect(PlayerLook.state(atEnd: true, paused: true, waiting: false, soundIsNotComing: false) == .done)
        #expect(PlayerLook.state(atEnd: false, paused: false, waiting: true, soundIsNotComing: false) == .makingSound)
        // The sound is not coming: the text is read on the screen, and nothing says that it plays.
        #expect(PlayerLook.state(atEnd: false, paused: false, waiting: true, soundIsNotComing: true) == .byHand)
        // A pause while the sound is being made is still a pause.
        #expect(PlayerLook.state(atEnd: false, paused: true, waiting: true, soundIsNotComing: false) == .paused)
    }

    @Test func theStateIsSaidInKellysWords() {
        #expect(PlayerLook.word(.playing) == "Spelar i AirPods")
        #expect(PlayerLook.word(.paused) == "Pausad")
        #expect(PlayerLook.word(.done) == "Klart")
        #expect(PlayerLook.word(.makingSound) == "Gör ljudet …")
        #expect(PlayerLook.word(.byHand) == "Spelar inte")
        // Ke111 §11: while the phone's own voice reads, the player says so.
        #expect(PlayerLook.word(.playing, phoneVoice: true) == "Spelar i AirPods · Telefonens röst")
        #expect(PlayerLook.word(.paused, phoneVoice: true) == "Pausad")
    }

    // MARK: Under the line

    @Test func thePlaceIsTheSentenceTheClipOrTheRound() {
        #expect(PlayerLook.place(clip: nil, lap: nil, sentence: 2, count: 4) == "Mening 3 av 4")
        #expect(PlayerLook.place(clip: nil, lap: nil, sentence: 9, count: 4) == "Mening 4 av 4") // never past the end
        #expect(PlayerLook.place(clip: (2, 3), lap: 5, sentence: 0, count: 9) == "Klipp 2 av 3")
        // Ke111 §13: with repetition the sentence stands first, then the round.
        #expect(PlayerLook.place(clip: nil, lap: 3, sentence: 1, count: 2) == "Mening 2 av 2 · Varv 3")
        #expect(!PlayerLook.place(clip: nil, lap: nil, sentence: 0, count: 2).contains("Stycke"))
    }

    @Test func theTimeLeftIsTheTextsOrTheRepetitions() {
        // Read once: about what is left of the text.
        #expect(PlayerLook.timeLeft(atEnd: false, untilStopped: false, repeats: false, repeatLeft: 0, onceLeft: 21) == "0:21 kvar")
        // Nothing can be said (in pace, or no text): no number that is made up.
        #expect(PlayerLook.timeLeft(atEnd: false, untilStopped: false, repeats: false, repeatLeft: 0, onceLeft: nil) == nil)
        // For a quarter of an hour: what is left of the quarter.
        #expect(PlayerLook.timeLeft(atEnd: false, untilStopped: false, repeats: true, repeatLeft: 417, onceLeft: 21) == "6:57 kvar")
        #expect(PlayerLook.timeLeft(atEnd: false, untilStopped: false, repeats: true, repeatLeft: 0, onceLeft: 21) == "sista varvet")
        // Until it is stopped there is no end to count down to.
        #expect(PlayerLook.timeLeft(atEnd: false, untilStopped: true, repeats: false, repeatLeft: 0, onceLeft: 21) == nil)
        #expect(PlayerLook.timeLeft(atEnd: true, untilStopped: false, repeats: false, repeatLeft: 0, onceLeft: 0) == nil)
    }

    // MARK: The line

    @Test func theLineFollowsTheTimeWhenItIsKnown() {
        #expect(PlayerLook.fraction(atEnd: false, sentence: 2, count: 4, time: (30, 120)) == 0.25)
        #expect(PlayerLook.fraction(atEnd: false, sentence: 2, count: 4, time: nil) == 0.5) // the sentences before this one
        #expect(PlayerLook.fraction(atEnd: true, sentence: 0, count: 4, time: (1, 120)) == 1)
        #expect(PlayerLook.fraction(atEnd: false, sentence: 0, count: 0, time: nil) == 0)
        #expect(PlayerLook.fraction(atEnd: false, sentence: 2, count: 4, time: (500, 120)) == 1) // never past the end
        #expect(PlayerLook.fraction(atEnd: false, sentence: 2, count: 4, time: (5, 0)) == 0.5) // no length: the sentences
        #expect(PlayerLook.fraction(atEnd: false, sentence: -3, count: 4, time: nil) == 0)
    }

    // MARK: The presses

    @Test func thePressesAreThreeShortWords() {
        #expect(PlayerLook.presses(paused: false, byHand: false).map(\.title) == ["Paus", "Nästa", "Förra"])
        #expect(PlayerLook.presses(paused: true, byHand: false).map(\.title) == ["Fortsätt", "Nästa", "Förra"])
        #expect(PlayerLook.presses(paused: false, byHand: false).map(\.dots) == [1, 2, 3])
        // Nothing plays, so there is nothing to pause: the sentence is moved by hand.
        #expect(PlayerLook.presses(paused: false, byHand: true).map(\.title) == ["Nästa", "Förra"])
        #expect(PlayerLook.presses(paused: false, byHand: true).map(\.dots) == [2, 3])
    }

    // MARK: The words

    @Test func theWordsAreKellys() {
        #expect(PlayerLook.resumesLine == "Fortsätter från början av meningen.")
        #expect(PlayerLook.endTitle == "Slut på texten")
        #expect(PlayerLook.endLine(title: "Fotosyntesen") == "Du har lyssnat på hela Fotosyntesen.")
        #expect(PlayerLook.hide == "Göm spelaren")
        func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }
        #expect(en("Fortsätter från början av meningen.") == "Resumes from the start of the sentence.")
        #expect(String(format: en("Du har lyssnat på hela %@."), "Fotosyntesen") == "You've listened to all of Fotosyntesen.")
        #expect(en("Göm spelaren") == "Hide player")
        #expect(String(format: en("Varv %lld"), 3) == "Round 3")
        #expect(en("Förra") == "Back")
        #expect(en("sista varvet") == "last round")
    }

    // MARK: The play card on Start (§6)

    @Test func theCardSaysTheSentenceAndTheTimeLeft() {
        #expect(PlayerLook.cardLine(clip: nil, sentence: 3, count: 12, timeLeft: "0:21 kvar", phoneVoice: false, paused: false)
                == "Mening 4 av 12 · 0:21 kvar")
        #expect(PlayerLook.cardLine(clip: (2, 3), sentence: 0, count: 5, timeLeft: nil, phoneVoice: false, paused: false) == "Klipp 2 av 3")
        #expect(PlayerLook.cardLine(clip: nil, sentence: 0, count: 2, timeLeft: nil, phoneVoice: true, paused: true)
                == "Mening 1 av 2 · Telefonens röst · pausad")
    }

    /// Ke111 §12 (Kelly): "Mening 2 av 2 · 7:04 kvar" looked wrong. A text that goes round for a time says the round.
    @Test func theCardSaysTheRoundWhenTheTimeIsTheChosenTimes() {
        #expect(PlayerLook.cardLine(clip: nil, sentence: 1, count: 2, lap: 3, timeLeft: "7:04 kvar", phoneVoice: false, paused: false)
                == "Mening 2 av 2 · Varv 3 · 7:04 kvar")
        // A band's clip is its own place; the round is not said there.
        #expect(PlayerLook.cardLine(clip: (2, 3), sentence: 0, count: 5, lap: 3, timeLeft: nil, phoneVoice: false, paused: false) == "Klipp 2 av 3")
    }

    // MARK: No sound could be made (D340)

    /// The ear was told "Ljudet gick inte att göra. Öppna EarMind." and the text is paused. The screen that is
    /// opened says why it stands still and what to do, and so does the card on Start.
    @Test func whenNoSoundCouldBeMadeTheScreenSaysSoAndHowToTryAgain() {
        #expect(PlayerLook.pausedLine(noSound: false) == "Fortsätter från början av meningen.")
        #expect(PlayerLook.pausedLine(noSound: true) == "Ljudet gick inte att göra. Tryck på spela för att försöka igen.")
        #expect(PlayerLook.cardLine(clip: nil, sentence: 3, count: 12, timeLeft: "0:21 kvar", phoneVoice: false, paused: true, noSound: true)
                == "Ljudet gick inte att göra")
        // Once it plays again the line is the usual one, whatever the flag still says.
        #expect(PlayerLook.cardLine(clip: nil, sentence: 3, count: 12, timeLeft: nil, phoneVoice: false, paused: false, noSound: true)
                == "Mening 4 av 12")
        func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }
        #expect(en("Ljudet gick inte att göra. Tryck på spela för att försöka igen.") == "The sound couldn't be made. Press play to try again.")
        #expect(en("Ljudet gick inte att göra") == "The sound couldn't be made")
    }
}

/// Ke111 §10e: the voice list is short. The voices under review stand under "Fler röster", closed until it is
/// tapped, and open from the start only when the chosen voice is one of them (the check mark must be seen).
@MainActor
@Suite struct Ke111VoiceListTests {
    @Test func moreVoicesAreClosedUntilTheChosenOneIsAmongThem() {
        #expect(SayVoicesSheet.moreTitle == "Fler röster")
        #expect(!SayVoicesSheet.showsMore(chosen: "astrid", more: ["hindi", "maja"]))
        #expect(SayVoicesSheet.showsMore(chosen: "hindi", more: ["hindi", "maja"]))
        #expect(!SayVoicesSheet.showsMore(chosen: "", more: []))
    }
}

/// Ke111 §10b: nothing to read before the first sound of a text. The player says the one press that is needed, the
/// first three times.
@MainActor
@Suite struct Ke111ControlsTests {
    @Test func aTextStartsWithoutTheCheckAndAnExamKeepsIt() {
        #expect(!PlayerLook.checksControlsFirst(isText: true, checked: false))
        #expect(!PlayerLook.checksControlsFirst(isText: true, checked: true))
        #expect(PlayerLook.checksControlsFirst(isText: false, checked: false))
        #expect(!PlayerLook.checksControlsFirst(isText: false, checked: true))
    }

    @Test func theOnePressIsSaidThreeTimes() {
        #expect(PlayerLook.showsPauseHint(shownBefore: 0))
        #expect(PlayerLook.showsPauseHint(shownBefore: 2))
        #expect(!PlayerLook.showsPauseHint(shownBefore: 3))
        #expect(PlayerLook.pauseHint == "Tryck en gång på AirPods för att pausa.")
        let en = AppLanguage.en.bundle.localizedString(forKey: "Tryck en gång på AirPods för att pausa.", value: "(missing)", table: nil)
        #expect(en == "Press once on your AirPods to pause.")
    }
}

/// Ke111 §10d: "3 dagar i rad" with its flame is gone from Start. The days in a row are said as a whole sentence
/// in the summary after an exam, from the second day.
@MainActor
@Suite struct Ke111StreakTests {
    @Test func theDaysInARowAreSaidAfterAnExamFromTheSecondDay() {
        #expect(PracticeSummaryText.streak(0) == nil)
        #expect(PracticeSummaryText.streak(1) == nil)
        #expect(PracticeSummaryText.streak(3) == "Du har övat 3 dagar i rad.")
    }
}

/// Ke111 §12 (Kelly's review of Start, 17 Dec).
@MainActor
@Suite struct Ke111StartReviewTests {
    /// The system's segments do not grow with the text: from the first of the largest sizes När? is a row with a menu.
    @Test func whenIsARowWithAMenuAtTheLargestTextSizes() {
        #expect(SayStart.whenIsARow(largeText: true))
        #expect(!SayStart.whenIsARow(largeText: false))
    }

    /// §13: an exam's pause says "från början av frågan" over a question; in an answer it is the sentence.
    /// §15: with the largest text the top has the name; the state has a row only when the buttons do not say it.
    @Test func withTheLargestTextTheStateIsShownOnlyWhenTheButtonsDoNotSayIt() {
        #expect(!PlayerLook.largeTextShowsState(.playing, phoneVoice: false))
        #expect(PlayerLook.largeTextShowsState(.playing, phoneVoice: true))
        #expect(!PlayerLook.largeTextShowsState(.paused, phoneVoice: false))
        #expect(!PlayerLook.largeTextShowsState(.done, phoneVoice: true))
        #expect(PlayerLook.largeTextShowsState(.makingSound, phoneVoice: false))
        #expect(PlayerLook.largeTextShowsState(.byHand, phoneVoice: false))
    }

    /// §15: Klistra in always has room, also before the system has drawn it, and more room with larger text.
    @Test func pasteHasRoomBeforeTheSystemHasDrawnIt() {
        let usual = SayPasteButton.roomBeforeDrawn(UITraitCollection(preferredContentSizeCategory: .large))
        let large = SayPasteButton.roomBeforeDrawn(UITraitCollection(preferredContentSizeCategory: .accessibilityLarge))
        #expect(usual.width > 80 && usual.height >= SayToolStyle.height)
        #expect(large.width > usual.width)
    }

    @Test func anExamsPauseSaysWhereTheSoundGoesOn() {
        // A question is one sentence: it is read from its start.
        #expect(PlayerLook.examResume(readingAnswer: false, answerSentences: 3) == .question)
        // An answer of one sentence: from the answer's start (§14).
        #expect(PlayerLook.examResume(readingAnswer: true, answerSentences: 1) == .answer)
        // A longer answer goes on from the sentence, so the screen does not promise the whole answer again.
        #expect(PlayerLook.examResume(readingAnswer: true, answerSentences: 2) == .sentence)
    }

    /// The sentences are counted as the player counts them when it goes on (`RepetitionTrack.longSentenceStart`).
    @Test func anAnswersSentencesAreCountedAsThePlayerCountsThem() {
        let file = URL(fileURLWithPath: "/tmp/a.m4a")
        // No sentence times from the server: the start, and the short answer's end.
        let plain = RepetitionTrack(question: file, long: file, short: .prefix(ofLongUntil: 3))
        #expect(PlayerLook.answerSentences(short: false, track: plain) == 2)
        #expect(PlayerLook.answerSentences(short: true, track: plain) == 1) // the short answer is the first sentence
        // The server's sentence times.
        let timed = RepetitionTrack(question: file, long: file, short: .prefix(ofLongUntil: 3), longSentenceStarts: [0, 3, 7.5])
        #expect(PlayerLook.answerSentences(short: false, track: timed) == 3)
        #expect(PlayerLook.answerSentences(short: true, track: timed) == 1)
        // A long answer of one sentence, with a short answer in a file of its own.
        let one = RepetitionTrack(question: file, long: file, short: .file(file), longSentenceStarts: [0])
        #expect(PlayerLook.answerSentences(short: false, track: one) == 1)
        // A short answer in a file of its own goes on by the same sentence times: counted as they are, the careful way.
        let ownFile = RepetitionTrack(question: file, long: file, short: .file(file), longSentenceStarts: [0, 3, 7.5])
        #expect(PlayerLook.answerSentences(short: true, track: ownFile) == 3)
        // The sound is not known: the careful word.
        #expect(PlayerLook.answerSentences(short: false, track: nil) == 2)
    }

    /// "Nej till 9": the band's line says who reads, as a text's. Each clip keeps its own voice, so there is a name
    /// only when all the texts have the same one.
    @Test func theBandsLineNamesTheVoiceOnlyWhenAllItsTextsHaveTheSame() {
        let names = ["a": "Astrid", "g": "Gustav"]
        func voice(_ sounds: [SaySound]) -> String? {
            SayStart.bandVoice(sounds, name: { names[$0] }, defaultName: "Elsa", mixTitle: "Blandat")
        }
        #expect(voice([SaySound(voiceID: "a"), SaySound(voiceID: "a", style: "lugn")]) == "Astrid")
        #expect(voice([SaySound(voiceID: "a"), SaySound(voiceID: "g")]) == nil)
        #expect(voice([.plain, .plain]) == "Elsa") // no voice chosen: the default reads
        #expect(voice([.plain, SaySound(voiceID: "a")]) == nil)
        #expect(voice([SaySound(mix: true), SaySound(mix: true)]) == "Blandat")
        #expect(voice([SaySound(mix: true), .plain]) == nil)
        #expect(voice([SaySound(voiceID: "okänd")]) == nil) // a voice that is no longer in the list
        #expect(voice([]) == nil) // only one's own sound: nobody reads
        #expect(SayStart.line(summary: "Nu, en gång", voice: voice([SaySound(voiceID: "a")]), cost: "240 krediter")
            == ["Nu, en gång", "Astrid", "240 krediter"])
    }
}
