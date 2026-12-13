import Foundation
import Testing
import UIKit
@testable import Lumen

/// Ke111 (D335, Kelly's review `docs/design/genomgang-1-1.md` §2–§4): putting notes in, choosing a voice and pressing
/// Spela is to be obvious. The field for the notes lies open on Start; with a text there is one button and one line
/// that says what happens and what it costs; everything else is in the sheet "Uppspelning".
/// What the screen shows and says is decided in `SayStart` and tested here. No server, no sound, 0 ElevenLabs (D180).
@MainActor
@Suite struct Ke111SayStartTests {
    private let all = SayStart.choices(clips: true)

    // MARK: §2, the field lies open

    @Test func theFieldLiesOpenUnderTheQuestion() {
        #expect(SayStart.stand(chosen: nil, plays: false, bandShown: false, offered: all) == .field, "nothing has to be chosen first")
        #expect(SayStart.stand(chosen: .write, plays: false, bandShown: false, offered: all) == .field)
        #expect(SayStart.stand(chosen: nil, plays: false, bandShown: false, offered: SayStart.choices(clips: false)) == .field)
        #expect(SayStartText.notesPrompt == "Skriv eller klistra in dina anteckningar")
    }

    @Test func recordingAndVideoOpenWhereTheFieldStood() {
        #expect(SayStart.stand(chosen: .record, plays: false, bandShown: false, offered: all) == .open(.record))
        #expect(SayStart.stand(chosen: .video, plays: false, bandShown: false, offered: all) == .open(.video))
        #expect(SayStart.stand(chosen: .record, plays: false, bandShown: false, offered: [.write]) == .field, "a choice that is not on offer opens nothing")
    }

    /// A178: with clips on the band (or a band that waits) the band stands there; "Skriv" on it opens the field.
    @Test func theBandStandsThereWhenItHasClips() {
        #expect(SayStart.stand(chosen: nil, plays: false, bandShown: true, offered: all) == .band)
        #expect(SayStart.stand(chosen: .write, plays: false, bandShown: true, offered: all) == .field)
        #expect(SayStart.goesBackToBand(chosen: .write, bandShown: true), "the field then has a way back to the band")
        #expect(!SayStart.goesBackToBand(chosen: .write, bandShown: false), "on Start itself there is nothing to go back to")
        #expect(!SayStart.goesBackToBand(chosen: nil, bandShown: true))
    }

    /// §6: what plays has its card at the top; the field stays under it, the band and an opened choice step aside.
    @Test func whileItPlaysTheFieldStaysAndTheRestStepsAside() {
        #expect(SayStart.stand(chosen: nil, plays: true, bandShown: false, offered: all) == .field)
        #expect(SayStart.stand(chosen: .write, plays: true, bandShown: true, offered: all) == .field)
        #expect(SayStart.stand(chosen: nil, plays: true, bandShown: true, offered: all) == .nothing)
        #expect(SayStart.stand(chosen: .record, plays: true, bandShown: false, offered: all) == .nothing)
    }

    @Test func recordAndVideoAreTwoRowsUnderTheEmptyField() {
        #expect(SayStart.rows(isEmpty: true, plays: false, bandShown: false, offered: all) == [.record, .video])
        #expect(SayStart.rows(isEmpty: false, plays: false, bandShown: false, offered: all).isEmpty, "with a text there is one button")
        #expect(SayStart.rows(isEmpty: true, plays: true, bandShown: false, offered: all).isEmpty, "nothing is recorded while something plays")
        #expect(SayStart.rows(isEmpty: true, plays: false, bandShown: true, offered: all).isEmpty, "the band has its own three")
        #expect(SayStart.rows(isEmpty: true, plays: false, bandShown: false, offered: [.write]).isEmpty)
        #expect(SayStartText.line(.record) == "Din egen röst, gratis.")
        #expect(SayStartText.line(.video) == "Ljudet spelas i dina AirPods.")
    }

    /// Klistra in · Fota · and one helper: Skriv åt mig, which becomes Sammanfatta for a long text (and Ångra after it).
    @Test func theThirdButtonIsTheHelperThatFitsTheText() {
        #expect(SayStart.helper(canUndo: false, offersSummary: false, hasWriter: true) == .write)
        #expect(SayStart.helper(canUndo: false, offersSummary: true, hasWriter: true) == .summarize)
        #expect(SayStart.helper(canUndo: true, offersSummary: true, hasWriter: true) == .undo)
        #expect(SayStart.helper(canUndo: true, offersSummary: false, hasWriter: false) == .undo, "what was shortened can always be undone")
        #expect(SayStart.helper(canUndo: false, offersSummary: true, hasWriter: false) == nil)
        #expect(SayStartText.paste == "Klistra in" && SayStartText.snap == "Fota")
        #expect(SayStartText.writeForMe == "Skriv åt mig" && SayStartText.summarize == "Sammanfatta")
    }

    // MARK: §3, with a text: one button and one line

    /// At most six rows and then "…"; fewer where the screen is low or the text is at its largest, so Spela is in sight.
    @Test func theFieldShowsAtMostSixRows() {
        #expect(SayStart.fieldRows(lowScreen: false, largeText: false) == 6)
        #expect(SayStart.fieldRows(lowScreen: true, largeText: false) == 4)
        #expect(SayStart.fieldRows(lowScreen: false, largeText: true) == 3)
        #expect(SayStart.fieldRows(lowScreen: true, largeText: true) == 3)
        #expect(SayStart.fieldMinHeight(lowScreen: false) == 104)
        #expect(SayStart.fieldMinHeight(lowScreen: true) < 104)
    }

    /// Kelly Ke104 (3): the question is the big heading over the open field; smaller where Spela would not be in sight.
    @Test func theQuestionIsBigOverTheOpenField() {
        #expect(SayStart.bigQuestion(stand: .field, lowScreen: false, isEmpty: true, plays: false))
        #expect(SayStart.bigQuestion(stand: .field, lowScreen: false, isEmpty: false, plays: true))
        #expect(SayStart.bigQuestion(stand: .field, lowScreen: true, isEmpty: true, plays: false))
        #expect(!SayStart.bigQuestion(stand: .field, lowScreen: true, isEmpty: false, plays: false), "an iPhone SE with a text")
        #expect(!SayStart.bigQuestion(stand: .field, lowScreen: true, isEmpty: true, plays: true))
        #expect(!SayStart.bigQuestion(stand: .band, lowScreen: false, isEmpty: true, plays: false))
        #expect(!SayStart.bigQuestion(stand: .open(.record), lowScreen: false, isEmpty: true, plays: false))
    }

    @Test func theButtonFollowsWhenItPlays() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Stockholm") ?? .current
        let sv = Locale(identifier: "sv_SE")
        let noon = calendar.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 12)) ?? Date()
        #expect(SayStartText.playNow(.now, now: noon, calendar: calendar, locale: sv) == "Spela i AirPods")
        #expect(SayStartText.playNow(.inAnHour, now: noon, calendar: calendar, locale: sv) == "Spela om en timme")
        let evening = SayWhen.time(hour: 19, minute: 0, after: noon, calendar: calendar)
        #expect(SayStartText.playNow(evening, now: noon, calendar: calendar, locale: sv) == "Spela 19:00")
        let morning = SayWhen.time(hour: 7, minute: 0, after: noon, calendar: calendar)
        #expect(SayStartText.playNow(morning, now: noon, calendar: calendar, locale: sv) == "Spela i morgon 07:00")
    }

    /// The length is never in the button: it stands in the line under it.
    @Test func theButtonSaysWhatSpelaWaitsFor() {
        #expect(SayStartText.mainTitle(starting: false, sheetIsUp: false, canRetry: false, when: .now) == "Spela i AirPods")
        #expect(SayStartText.mainTitle(starting: true, sheetIsUp: false, canRetry: false, when: .now) == "Gör ljudet …")
        #expect(SayStartText.mainTitle(starting: true, sheetIsUp: true, canRetry: false, when: .now) == "Spela i AirPods", "nothing is made before the answer about AI")
        #expect(SayStartText.mainTitle(starting: false, sheetIsUp: false, canRetry: true, when: .now) == "Försök igen")
    }

    @Test func theLineSaysWhenAndHowLong() {
        #expect(SayStartText.summary(.now, .once) == "Nu, en gång")
        #expect(SayStartText.summary(.inAnHour, .quarter) == "Om en timme, i en kvart")
        #expect(SayStartText.summary(.now, .hour) == "Nu, i en timme")
        #expect(SayStartText.summary(.now, .untilStopped) == "Nu, tills jag stoppar")
        #expect(SayStartText.summary(.now, .minutes(90)) == "Nu, i 1 tim 30 min")
    }

    @Test func theLineSaysWhatItCostsInAFewWords() {
        #expect(SayText.lineCost(cost: 120, left: 500, subscription: nil) == "120 krediter")
        #expect(SayText.lineCost(cost: 0, left: 500, subscription: nil) == "Gratis", "the sound is already made")
        #expect(SayText.lineCost(cost: 120, left: 88, subscription: nil) == "120 krediter · du har 88")
    }

    /// "Nu, en gång · Astrid · 120 krediter": the voice is always in the line (Kelly 13 Dec), the cost when it is known.
    @Test func theLineIsWhenTheVoiceAndTheCost() {
        #expect(SayStart.line(summary: "Nu, en gång", voice: "Astrid", cost: "120 krediter") == ["Nu, en gång", "Astrid", "120 krediter"])
        #expect(SayStart.line(summary: "Nu, en gång", voice: nil, cost: "Gratis") == ["Nu, en gång", "Gratis"])
        #expect(SayStart.line(summary: "Nu, en gång", voice: "Astrid", cost: nil) == ["Nu, en gång", "Astrid"], "no empty place while the server has not answered")
        #expect(SayStart.line(summary: "Nu, en gång", voice: "", cost: nil) == ["Nu, en gång"])
        #expect(SayStartText.change == "Ändra")
    }

    // MARK: §2, the credits and the bottom row

    /// The credits are not on Start. They come back, in orange, only when they do not cover the text in the field.
    @Test func theCreditsShowOnlyWhenTheyDoNotCoverTheText() {
        #expect(SayStartText.notEnough == "Krediterna räcker inte")
        #expect(ShopText.refill == "Fyll på")
        let stage = SayStage()
        #expect(!stage.creditsShort && !stage.fieldHasText)
        #expect(!SayStart.hidesBottomRow(fieldHasText: false, keyboardIsUp: false))
        #expect(SayStart.hidesBottomRow(fieldHasText: true, keyboardIsUp: false), "the row lay over the card's lower part")
        #expect(SayStart.hidesBottomRow(fieldHasText: false, keyboardIsUp: true))
    }

    // MARK: §4, the sheet Uppspelning

    @Test func theSheetHasTheSystemsWords() {
        #expect(SayStartText.playback == "Uppspelning")
        #expect(SayStartText.voice == "Röst" && SayStartText.speedTitle == "Hastighet")
        #expect(SayStartText.repeatsAreFree == "Upprepningar kostar inget. En ny röst blir nytt ljud.")
        #expect(SayStartText.time == "Tid")
        // "När?" as the system's segments: Nu · Om en timme · Välj tid… (or the chosen time).
        #expect(SayStart.whenSegment(.now) == 0 && SayStart.whenSegment(.inAnHour) == 1)
        #expect(SayStart.whenSegment(.at(Date(timeIntervalSince1970: 1_800_000_000))) == 2)
        #expect(NoteText.partsTitle == "Delar")
        #expect(NoteText.pickUp == "Fortsätt där du slutade")
    }

    /// §6: the card of what plays says where the reading is, without the word "Stycke".
    @Test func theCardOfWhatPlaysSaysTheSentence() {
        #expect(SayStartText.sentence(4, of: 12) == "Mening 4 av 12")
    }

    /// The toned buttons (the system's paste control among them) and the orange words in the bar pass AA.
    @Test func theTonedButtonsAndTheOrangeWordsPassAA() {
        for dark in [false, true] {
            #expect(contrast(SayText.accentUI, SayText.tonedUI, dark: dark) >= 4.5)
            #expect(contrast(SayText.warnUI, .systemGroupedBackground, dark: dark) >= 4.5)
            #expect(contrast(SayText.warnUI, .systemBackground, dark: dark) >= 4.5)
        }
    }

    // MARK: §3, the card follows the system

    private func luminance(_ color: UIColor, dark: Bool) -> CGFloat {
        let resolved = color.resolvedColor(with: UITraitCollection(userInterfaceStyle: dark ? .dark : .light))
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        resolved.getRed(&r, green: &g, blue: &b, alpha: &a)
        func part(_ v: CGFloat) -> CGFloat { v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * part(r) + 0.7152 * part(g) + 0.0722 * part(b)
    }

    private func contrast(_ a: UIColor, _ b: UIColor, dark: Bool) -> CGFloat {
        let (la, lb) = (luminance(a, dark: dark), luminance(b, dark: dark))
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }

    /// No black card of its own: white in light mode, the system's raised grey in dark mode, and the text is the
    /// system's. The second text on it passes AA in both.
    @Test func theCardIsTheSystemsInBothModes() {
        let card = UIColor(SayText.field)
        #expect(luminance(card, dark: false) > 0.9, "white in light mode")
        #expect(luminance(card, dark: true) < 0.05, "the system's dark card in dark mode")
        for dark in [false, true] {
            #expect(contrast(UIColor(SayText.ink), card, dark: dark) >= 7)
            #expect(contrast(UIColor(SayText.dim), card, dark: dark) >= 4.5)
        }
    }

    // MARK: The words in English (Kelly's tables)

    @Test func theWordsAreKellysInEnglish() {
        func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }
        #expect(en("Skriv eller klistra in dina anteckningar") == "Type or paste your notes")
        #expect(en("Klistra in") == "Paste" && en("Fota") == "Snap")
        #expect(en("Ljudet spelas i dina AirPods.") == "The sound plays in your AirPods.")
        #expect(en("Spela i AirPods") == "Play in AirPods")
        #expect(en("Krediterna räcker inte") == "Not enough credits")
        #expect(en("Uppspelning") == "Playback")
        #expect(en("Hastighet") == "Speed")
        #expect(en("Upprepningar kostar inget. En ny röst blir nytt ljud.") == "Repeats are free. A new voice makes new sound.")
        #expect(en("Rensa texten") == "Clear the text")
        #expect(en("en gång") == "once" && en("i en kvart") == "for 15 minutes")
    }

    // MARK: A text with a saved place (Ke111 §3, Schrute's resume point D338)

    @Test func aTextWithASavedPlaceGoesOnFromIt() {
        #expect(SayStart.continues(hasPlace: true, when: .now))
        #expect(!SayStart.continues(hasPlace: false, when: .now))
        #expect(!SayStart.continues(hasPlace: true, when: .inAnHour), "what is to start later starts from its beginning")
        // The button goes on; Spela never writes over the place unless Börja om was chosen.
        #expect(SayStartText.mainTitle(starting: false, sheetIsUp: false, canRetry: false, when: .now, continues: true) == "Fortsätt")
        #expect(SayStartText.mainTitle(starting: true, sheetIsUp: false, canRetry: false, when: .now, continues: true) == "Gör ljudet …")
        #expect(SayStartText.mainTitle(starting: false, sheetIsUp: false, canRetry: true, when: .now, continues: true) == "Försök igen")
        #expect(SayStartText.mainTitle(starting: false, sheetIsUp: false, canRetry: false, when: .now, continues: false) == "Spela i AirPods")
        // The line under it says where: the saved sentence is counted from 0, the line from 1.
        #expect(SayStartText.leftAt(sentence: 6, of: 12) == "Mening 7 av 12")
        #expect(SayStartText.leftAt(sentence: 40, of: 12) == "Mening 12 av 12", "never past the end")
        #expect(SayStartText.startOver == "Börja om" && SayStartText.goOn == "Fortsätt")
        func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }
        #expect(en("Fortsätt") == "Continue" && en("Börja om") == "Start over")
    }


    // MARK: Kolla texten (Ke111 §8): the photo goes straight to sound

    @Test func kollaTextenHasSpelaAtItsFoot() {
        // The filled button the whole width and "Ändra texten först" under it; with the keyboard up the two share
        // one row, so the text that is corrected keeps its room and both are still within reach.
        #expect(CheckTextSheet.foot(found: true, canPlay: true, keyboardIsUp: false) == .stacked)
        #expect(CheckTextSheet.foot(found: true, canPlay: true, keyboardIsUp: true) == .row)
        #expect(CheckTextSheet.foot(found: false, canPlay: true, keyboardIsUp: false) == nil, "nothing to play before a text is read")
        #expect(CheckTextSheet.foot(found: true, canPlay: false, keyboardIsUp: false) == .doneOnly, "where nothing can play it")
        #expect(NoteText.editFirst == "Ändra texten först")
        #expect(NoteText.readOnPhone == "Bilden sparas inte.")
        #expect(CheckTextSheet.topLine(uncertain: false) == "Bilden sparas inte.")
        #expect(CheckTextSheet.topLine(uncertain: true) == "Bilden sparas inte. Prickade rader var svåra att läsa.")
        func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }
        #expect(en("Ändra texten först") == "Edit the text first")
        #expect(en("Bilden sparas inte.") == "The photo isn't saved.")
    }

}
