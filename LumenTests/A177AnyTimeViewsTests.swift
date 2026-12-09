import Foundation
import Testing
@testable import Lumen

/// A177 (D287, Aron 2026-12-01: play at any time and repeat for as long as one likes; Kelly Ke103 §11): what the
/// views add to Angela Schrute's A176. The wheels' answers, which answer is the free one on a row, and the card's
/// words while it plays with no end. No sound, no network, 0 ElevenLabs.
@MainActor
@Suite struct A177AnyTimeViewsTests {
    /// "Välj längd…": hours and minutes as minutes; never nothing, never more than a day.
    @Test func theLengthWheelGivesMinutes() {
        #expect(SayLengthSheet.total(hours: 1, minutes: 30) == 90)
        #expect(SayLengthSheet.total(hours: 0, minutes: 45) == 45)
        #expect(SayLengthSheet.total(hours: 0, minutes: 0) == 1, "nothing is one minute")
        #expect(SayLengthSheet.total(hours: 24, minutes: 59) == SayHowLong.longest, "at most a day")
        #expect(SayHowLong.minutes(SayLengthSheet.total(hours: 1, minutes: 30)).rawValue == 90, "kept as the row keeps it")
        #expect(SayStartText.title(SayHowLong.minutes(90)) == "1 tim 30 min")
    }

    /// "Välj tid…": the wheel's hour and minute are the next time the clock says so.
    @Test func theTimeWheelGivesTheNextTimeTheClockSaysSo() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Stockholm"))
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 22, minute: 15)))
        let morning = SayWhen.time(hour: 7, minute: 0, after: now, calendar: calendar)
        let start = try #require(morning.date(from: now, calendar: calendar))
        #expect(calendar.component(.day, from: start) == 2 && calendar.component(.hour, from: start) == 7, "a time that has been today is tomorrow's")
        let tonight = SayWhen.time(hour: 23, minute: 30, after: now, calendar: calendar)
        #expect(calendar.component(.day, from: try #require(tonight.date(from: now, calendar: calendar))) == 1)
        #expect(morning.isLater && !SayWhen.now.isLater)
    }

    /// The row's last button: the fixed answers stand by themselves; a free answer is said on the button that opens
    /// the wheel.
    @Test func aFreeAnswerIsNotOneOfTheRowsOwn() {
        #expect(SayHowLong.offered == [.once, .quarter, .hour, .untilStopped])
        #expect(!SayHowLong.offered.contains(.minutes(90)), "a chosen length stands on the last button")
        #expect(SayHowLong.offered.contains(.minutes(60)), "an hour chosen on the wheel is the row's own hour")
        #expect(SayWhen.allCases == [.now, .inAnHour])
        #expect(!SayWhen.allCases.contains(.at(Date(timeIntervalSince1970: 1_800_000_000))))
        #expect(SayStartText.pickTime == "Välj tid…" && SayStartText.pickLength == "Välj längd…")
    }

    @Test func theCardSaysWhenItPlaysWithNoEnd() {
        #expect(SayStartText.untilStopped == "Upprepas tills du stoppar")
        #expect(SayText.spokenPlaying(voice: "Astrid", secondsLeft: 0, paused: false, untilStopped: true)
                == "Spelar i AirPods med Astrid, Upprepas tills du stoppar")
        #expect(SayText.spokenPlaying(voice: nil, secondsLeft: 0, paused: true, once: true) == "Spelar i AirPods, en gång, pausad")
        #expect(SayHowLong.untilStopped.isUntilStopped && SayHowLong.untilStopped.repeatMinutes == nil)
    }

    @Test func theWheelsWordsAreKellys() {
        func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }
        #expect(SayStartText.whenStart == "När ska det börja?" && en("När ska det börja?") == "When should it start?")
        #expect(en("Välj tid…") == "Pick a time…" && en("Välj längd…") == "Pick a length…")
        #expect(SayStartText.hoursUnit == "tim" && en("tim") == "h")
        #expect(SayStartText.minutesUnit == "min" && en("min") == "min")
        #expect(SayStartText.keepAirPodsIn == "Ha dina AirPods i." && en("Ha dina AirPods i.") == "Keep your AirPods in.")
        #expect(SayBandText.battery == "Det drar batteri. Ladda gärna telefonen.")
    }

    /// Kelly Ke104 (part 2): on an iPhone SE the card is tighter, so Spela is in sight without scrolling.
    @Test func aLowScreenIsAnIPhoneSE() {
        #expect(SayStart.isLow(screenHeight: 667), "iPhone SE")
        #expect(!SayStart.isLow(screenHeight: 812), "iPhone mini")
        #expect(!SayStart.isLow(screenHeight: 874) && !SayStart.isLow(screenHeight: nil))
    }

    /// Kelly (2026-12-01 19:32): there the two questions are one row with what is chosen and "Ändra", until it is
    /// pressed; on other screens the rows stand as they are.
    @Test func onALowScreenTheTwoQuestionsAreOneRowUntilChangeIsPressed() {
        #expect(SayStart.foldsAnswers(lowScreen: true, unfolded: false))
        #expect(!SayStart.foldsAnswers(lowScreen: true, unfolded: true))
        #expect(!SayStart.foldsAnswers(lowScreen: false, unfolded: false))
        #expect(SayStartText.answers(.now, .once) == "Nu · En gång")
        #expect(SayStartText.answers(.inAnHour, .untilStopped) == "Om en timme · Tills jag stoppar")
        #expect(SayStartText.answers(.now, .minutes(90)) == "Nu · 1 tim 30 min")
        #expect(SayStartText.change == "Ändra")
    }

    /// Pictures at the largest text (2026-12-01): one and a half choice fit the first screen. There a choice says its
    /// title only; a text that is already written is always said.
    @Test func atTheLargestTextAChoiceSaysItsTitleOnly() {
        #expect(SayStart.showsChoiceLine(largeText: false, hasDraft: false))
        #expect(!SayStart.showsChoiceLine(largeText: true, hasDraft: false))
        #expect(SayStart.showsChoiceLine(largeText: true, hasDraft: true) && SayStart.showsChoiceLine(largeText: false, hasDraft: true))
    }

    /// Kelly (2026-12-09): while the sound is made Spela was grey with only a spinner. It says "Gör ljudet …" then;
    /// not while the sheet about third-party AI is up (nothing is made before the answer), and never when it is
    /// "Försök igen".
    @Test func spelaSaysThatTheSoundIsBeingMade() {
        #expect(SayStartText.playTitle(starting: true, sheetIsUp: false, canRetry: false, when: .now, howLong: .once) == "Gör ljudet …")
        #expect(SayStartText.playTitle(starting: true, sheetIsUp: true, canRetry: false, when: .now, howLong: .once) == "Spela nu")
        #expect(SayStartText.playTitle(starting: false, sheetIsUp: false, canRetry: false, when: .now, howLong: .quarter) == "Spela i en kvart")
        #expect(SayStartText.playTitle(starting: false, sheetIsUp: false, canRetry: true, when: .now, howLong: .once) == "Försök igen")
        func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }
        #expect(en("Gör ljudet …") == "Making audio …") // Kelly 2026-12-09: "Creating audio" was cut in the button at the largest text
    }

    /// Kelly (2026-12-01 21:40): with a clock time and a length chosen the button broke on two rows. The button
    /// then says the time only, and the length stands in the line above it, before the battery's words.
    @Test func withAChosenTimeTheButtonSaysTheTimeAndTheLineTheLength() {
        let now = A176.date(1, 22, 0), calendar = A176.calendar, sv = A176.swedish
        let morning = SayWhen.at(A176.date(2, 7, 0)), tonight = SayWhen.at(A176.date(1, 23, 30))
        func button(_ when: SayWhen, _ howLong: SayHowLong) -> String {
            SayStartText.button(when, howLong, now: now, calendar: calendar, locale: sv)
        }
        func line(_ when: SayWhen, _ howLong: SayHowLong) -> String? {
            SayStartText.underLine(when, howLong, now: now, calendar: calendar)
        }
        #expect(button(morning, .minutes(90)) == "Spela i morgon 07:00")
        // D298 (A182, Angela Schrute): a start more than an hour away comes by its reminder and no silence waits
        // through the night, so only "Tills jag stoppar" is said to draw battery.
        #expect(line(morning, .minutes(90)) == "I 1 tim 30 min.")
        #expect(button(tonight, .hour) == "Spela 23:30" && line(tonight, .hour) == "I en timme.")
        #expect(line(tonight, .quarter) == "I en kvart.")
        #expect(button(tonight, .untilStopped) == "Spela 23:30")
        #expect(line(tonight, .untilStopped) == "Tills du stoppar. Det drar batteri. Ladda gärna telefonen.")
        // Once: the button says all there is, and there is no line (D298: a long wait draws no battery any more).
        #expect(button(tonight, .once) == "Spela 23:30" && line(tonight, .once) == nil)
        #expect(line(morning, .once) == nil)
        // Nu and Om en timme are as before: the length is in the button.
        #expect(button(.now, .once) == "Spela nu" && line(.now, .once) == nil)
        #expect(button(.now, .minutes(90)) == "Spela nu, i 1 tim 30 min" && line(.now, .minutes(90)) == nil)
        #expect(button(.inAnHour, .quarter) == "Spela om en timme, i en kvart" && line(.inAnHour, .quarter) == nil)
        #expect(button(.now, .untilStopped) == "Spela nu, tills jag stoppar")
        #expect(line(.now, .untilStopped) == "Det drar batteri. Ladda gärna telefonen.")
        func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }
        #expect(String(format: en("I %@."), "1 h 30 min") == "For 1 h 30 min." && en("Tills du stoppar.") == "Until you stop.")
    }

    /// Kelly Ke105 (2026-12-01): the band's heading stood in Swedish in the English app. The catalog had the numbers
    /// as text ("%@") where the compiler asks for whole numbers ("%lld"), so the English was never found. The same
    /// for "Klipp 2 av 3" and a chosen length.
    @Test func theBandsWordsAreFoundInEnglish() {
        func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }
        #expect(String(format: en("Ditt band · %lld klipp · ca %lld min"), 2, 1) == "Your playlist · 2 clips · about 1 min")
        #expect(String(format: en("Klipp %lld av %lld"), 2, 3) == "Clip 2 of 3")
        #expect(String(format: en("%lld tim %lld min"), 1, 30) == "1 h 30 min")
        #expect(SayBandText.summary(clips: 2, seconds: 60) == "Ditt band · 2 klipp · ca 1 min")
    }
}
