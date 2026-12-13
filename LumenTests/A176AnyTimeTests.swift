import Foundation
import Testing
@testable import Lumen

/// A176 (D287, Aron 2026-12-01: "det måste såklart gå att spela upp den när som helst inte bara om en timma och
/// upprepa hur länge som helst"). When: now, in an hour, or a clock time today or tomorrow. How long: once, any
/// number of minutes, or until Stoppa. The wait, the Lock Screen's countdown and the reminder are D281's, for any time.
/// The mock player and pretend reminders only: no sound, no network, 0 ElevenLabs characters (D180).
@MainActor
enum A176 {
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Stockholm") ?? .gmt
        return calendar
    }
    static let swedish = Locale(identifier: "sv_SE")

    static func date(_ day: Int, _ hour: Int, _ minute: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute)) ?? Date(timeIntervalSince1970: 0)
    }
}

@MainActor
@Suite struct A176WhenTests {
    let calendar = A176.calendar

    @Test func aClockTimeTwoMinutesAheadIsToday() {
        let now = A176.date(1, 9, 58)
        let when = SayWhen.time(hour: 10, minute: 0, after: now, calendar: calendar)
        #expect(when == .at(A176.date(1, 10, 0)))
        #expect(when.date(from: now, calendar: calendar)?.timeIntervalSince(now) == 120)
        #expect(when.isLater)
    }

    @Test func sevenInTheMorningAskedForInTheEveningIsTomorrow() {
        let now = A176.date(1, 22, 0)
        #expect(SayWhen.time(hour: 7, minute: 0, after: now, calendar: calendar) == .at(A176.date(2, 7, 0)))
    }

    @Test func aClockTimeThatHasPassedIsTomorrow() {
        let now = A176.date(1, 9, 0)
        #expect(SayWhen.time(hour: 7, minute: 0, after: now, calendar: calendar) == .at(A176.date(2, 7, 0)))
        #expect(SayWhen.time(hour: 9, minute: 0, after: now, calendar: calendar) == .at(A176.date(2, 9, 0)), "this very minute is tomorrow's")
        // A time chosen earlier, still on the row when it has passed: the same clock time the next day.
        #expect(SayWhen.at(A176.date(1, 7, 0)).date(from: now, calendar: calendar) == A176.date(2, 7, 0))
        #expect(SayWhen.at(A176.date(1, 7, 0)).date(from: A176.date(3, 12, 0), calendar: calendar) == A176.date(4, 7, 0))
    }

    @Test func nowAndInAnHourAreAsBefore() {
        let now = A176.date(1, 9, 0)
        #expect(SayWhen.now.date(from: now) == nil && !SayWhen.now.isLater)
        #expect(SayWhen.inAnHour.date(from: now) == now.addingTimeInterval(3_600))
        #expect(SayWhen.allCases == [.now, .inAnHour], "the row's own two; a chosen time is one more")
    }

    @Test func theChoiceKeepsItsName() {
        let at = SayWhen.at(A176.date(2, 7, 0))
        #expect(SayWhen(rawValue: at.rawValue) == at)
        #expect(SayWhen(rawValue: "now") == .now && SayWhen(rawValue: "inAnHour") == .inAnHour && SayWhen(rawValue: "x") == nil)
        #expect(SayWhen.now.rawValue == "now" && SayWhen.inAnHour.rawValue == "inAnHour")
    }
}

@MainActor
@Suite struct A176HowLongTests {
    @Test func anyNumberOfMinutesAndNoEnd() {
        #expect(SayHowLong.minutes(90).repeatMinutes == 90 && !SayHowLong.minutes(90).isUntilStopped)
        #expect(SayHowLong.untilStopped.repeatMinutes == nil && SayHowLong.untilStopped.isUntilStopped)
        #expect(SayHowLong.once.repeatMinutes == nil && !SayHowLong.once.isUntilStopped)
        #expect(SayHowLong.quarter == .minutes(15) && SayHowLong.hour == .minutes(60))
        #expect(SayHowLong.allCases == [.once, .quarter, .hour], "the row as it was (D281)")
        #expect(SayHowLong.offered == [.once, .quarter, .hour, .untilStopped])
        #expect(SayHowLong(repeatMinutes: nil) == .once && SayHowLong(repeatMinutes: 90) == .minutes(90))
        #expect(SayHowLong(repeatMinutes: 15, untilStopped: true) == .untilStopped)
    }

    @Test func whatOneChoseIsKept() {
        for choice in [SayHowLong.once, .quarter, .hour, .minutes(90), .minutes(1), .minutes(24 * 60), .untilStopped] {
            #expect(SayHowLong.chosen(stored: choice.rawValue) == choice)
        }
        #expect(SayHowLong.chosen(stored: SayHowLong.notChosen) == .once, "nothing chosen: once (D281)")
        #expect(SayHowLong.chosen(stored: 24 * 60 + 1) == .once && SayHowLong.chosen(stored: -7) == .once)
    }

    /// Kelly's words (Ke103, `docs/design/sag-enkelt.md` §11).
    @Test func theWordsSayExactlyWhatHappens() {
        let now = A176.date(1, 22, 0), calendar = A176.calendar, sv = A176.swedish
        func play(_ when: SayWhen, _ howLong: SayHowLong) -> String {
            SayStartText.play(when, howLong, now: now, calendar: calendar, locale: sv)
        }
        // As before (Ke99).
        #expect(play(.now, .once) == "Spela nu" && play(.now, .quarter) == "Spela i en kvart" && play(.now, .hour) == "Spela i en timme")
        #expect(play(.inAnHour, .once) == "Spela om en timme" && play(.inAnHour, .hour) == "Spela om en timme, i en timme")
        // D287.
        #expect(play(.now, .untilStopped) == "Spela nu, tills jag stoppar")
        #expect(play(.now, .minutes(90)) == "Spela nu, i 1 tim 30 min")
        #expect(play(.now, .minutes(45)) == "Spela nu, i 45 min" && play(.now, .minutes(120)) == "Spela nu, i 2 tim")
        #expect(play(.inAnHour, .untilStopped) == "Spela om en timme, tills jag stoppar")
        #expect(play(.at(A176.date(1, 23, 30)), .once) == "Spela 23:30")
        #expect(play(.at(A176.date(1, 23, 30)), .hour) == "Spela 23:30, i en timme")
        #expect(play(.at(A176.date(2, 7, 0)), .quarter) == "Spela i morgon 07:00, i en kvart")
        #expect(play(.at(A176.date(1, 7, 0)), .untilStopped) == "Spela i morgon 07:00, tills jag stoppar", "a time that has passed is tomorrow's")

        #expect(SayStartText.title(SayHowLong.untilStopped) == "Tills jag stoppar")
        #expect(SayStartText.title(SayHowLong.minutes(90)) == "1 tim 30 min" && SayStartText.title(SayHowLong.minutes(60)) == "I en timme")
        #expect(SayStartText.title(.at(A176.date(2, 7, 0)), now: now, calendar: calendar, locale: sv) == "I morgon 07:00")
        #expect(SayStartText.title(.at(A176.date(1, 23, 30)), now: now, calendar: calendar, locale: sv) == "23:30")
        #expect(SayStartText.title(.at(A176.date(1, 7, 0)), now: now, calendar: calendar, locale: sv) == "I morgon 07:00", "the choice says that it is tomorrow")
        #expect(SayStartText.untilStopped == "Upprepas tills du stoppar")
        #expect(SayStartText.pickTime == "Välj tid…" && SayStartText.pickLength == "Välj längd…")
    }

    @Test func theWaitSaysTheMinutesOrTheClockTime() {
        let now = A176.date(1, 22, 0), calendar = A176.calendar, sv = A176.swedish
        func starts(_ date: Date, clock: Bool) -> String { SayBandText.starts(at: date, now: now, clock: clock, calendar: calendar, locale: sv) }
        // "Om en timme" keeps its words: the minutes.
        #expect(starts(now.addingTimeInterval(3_600), clock: false) == "Startar om 60 min")
        #expect(starts(now.addingTimeInterval(120), clock: false) == "Startar om 2 min")
        // A chosen clock time is said as the clock time.
        #expect(starts(A176.date(1, 22, 2), clock: true) == "Startar 22:02", "in two minutes, as a clock time")
        #expect(starts(A176.date(1, 23, 30), clock: true) == "Startar 23:30")
        #expect(starts(A176.date(2, 7, 0), clock: true) == "Startar i morgon 07:00")
        // The last minute is the same for both.
        #expect(starts(now.addingTimeInterval(40), clock: true) == "Startar strax" && starts(now.addingTimeInterval(40), clock: false) == "Startar strax")
        // The line before Spela, and when the battery is mentioned.
        #expect(SayBandText.laterLine(.now, now: now, calendar: calendar, locale: sv) == nil)
        #expect(SayBandText.laterLine(.inAnHour, now: now, calendar: calendar, locale: sv) == "Det börjar om en timme. Ha dina AirPods i.")
        #expect(SayBandText.laterLine(.at(A176.date(1, 22, 45)), now: now, calendar: calendar, locale: sv) == "Det börjar 22:45. Ha dina AirPods i.")
        // D298 (A182): more than an hour away it comes by its reminder, and no wait draws battery through a night.
        #expect(SayBandText.laterLine(.at(A176.date(2, 7, 0)), now: now, calendar: calendar, locale: sv)
                == "Du får en påminnelse i morgon 07:00. Tryck på den, så börjar det i dina AirPods.")
        #expect(!SayBandText.saysBattery(.at(A176.date(2, 7, 0)), .once, now: now, calendar: calendar))
        #expect(SayBandText.saysBattery(.now, .untilStopped, now: now, calendar: calendar))
        #expect(!SayBandText.saysBattery(.inAnHour, .hour, now: now, calendar: calendar) && !SayBandText.saysBattery(.now, .once, now: now, calendar: calendar))
        #expect(SayBandText.battery == "Det drar batteri. Ladda gärna telefonen.")
    }
}

/// The band's side: any time and any length are handed to the wait and to the player as they are.
@MainActor
@Suite struct A176BandTests {
    @Test func aClockTimeStartsTheSameWaitAsOmEnTimme() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        let at = rig.clock.date.addingTimeInterval(120) // "om 2 minuter", as a clock time
        #expect(await rig.band.playLater(.at(at), .once))
        #expect(rig.waits.count == 1 && rig.waits[0].until == at && rig.prepared.count == 1)
        #expect(rig.waitClocks == [true], "a chosen clock time: the wait says the clock time")
        #expect(rig.band.later == SayLater(at: at, howLong: .once, clock: true) && rig.played.isEmpty)
        #expect(await rig.band.playLater(.inAnHour, .once) && rig.waitClocks == [true, false], "Om en timme counts the minutes")
        #expect(rig.reminders.scheduled.first == at.addingTimeInterval(SayBandModel.reminderDelay), "the reminder follows the chosen time")
    }

    /// D298 (A182): a start more than an hour away is kept as a plan and comes by its reminder; the silent wait is
    /// only for the last hour (`A182ReminderStartTests`).
    @Test func tomorrowAtSevenIsKeptWhenTheAppIsClosedAndComesByItsReminder() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        rig.clock.date = A176.date(1, 22, 0)
        let now = rig.clock.date
        let when = SayWhen.time(hour: 7, minute: 0, after: now, calendar: A176.calendar)
        let at = try #require(when.date(from: now, calendar: A176.calendar))
        #expect(at > now && at.timeIntervalSince(now) <= 24 * 3_600)
        #expect(await rig.band.playLater(when, .untilStopped))
        #expect(rig.waits.isEmpty && rig.reminders.scheduled == [at])
        let again = SayBandStore(folder: rig.folder)
        #expect(again.later?.at == at && again.later?.howLong == .untilStopped, "the plan and its length are there after the app was closed")
        rig.clock.date = at
        #expect(await rig.band.reminderCame(tapped: true) == .playing)
        #expect(rig.playedHowLong == [.untilStopped])
    }

    @Test func aClockTimeThatHasPassedIsWaitedForUntilTomorrow() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        let passed = rig.clock.date.addingTimeInterval(-2 * 3_600)
        #expect(await rig.band.playLater(.at(passed), .once))
        let until = try #require(rig.band.later?.at)
        #expect(until > rig.clock.date && until.timeIntervalSince(passed) == 24 * 3_600, "the same clock time, the next day")
        #expect(rig.played.isEmpty, "nothing plays now")
    }

    @Test func nowPlaysAtOnceForAnyLength() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        #expect(await rig.band.playLater(.now, .minutes(90)))
        #expect(await rig.band.play(.untilStopped) == .playing)
        #expect(await rig.band.play(repeatMinutes: 15) == .playing, "the old way in is the same")
        #expect(rig.playedHowLong == [.minutes(90), .untilStopped, .quarter] && rig.waits.isEmpty)
    }

    @Test func aPlanFromBeforeIsReadAsItWas() throws {
        let old = try JSONDecoder().decode(SayLater.self, from: Data(#"{"at": 800000000, "repeatMinutes": 15}"#.utf8))
        #expect(old.howLong == .quarter && old.untilStopped == nil)
        let once = try JSONDecoder().decode(SayLater.self, from: Data(#"{"at": 800000000}"#.utf8))
        #expect(once.howLong == .once)
        #expect(SayLater(at: Date(), howLong: .untilStopped).untilStopped == true && SayLater(at: Date(), howLong: .minutes(90)).repeatMinutes == 90)
    }
}

/// The whole way through the player: ninety minutes, no end, and Stoppa.
@MainActor
@Suite struct A176PlayTests {
    typealias MockSource = A78RepetitionTests.MockSource

    @Test func ninetyMinutesGoesRoundUntilNinetyMinutesHavePassed() throws {
        let source = MockSource(), timers = A174.Timers(), clock = A174.Clock()
        let session = A174.session(source, timers, clock)
        session.startReading(A172Notes.drill, saying: .init(repeatMinutes: 90)) { A172Notes.audio($0) }
        #expect(session.repeatSecondsLeft == 90 * 60)
        for _ in 0..<5 { source.last.finish() } // one round: the text's five files
        #expect(session.readingLap == 2)
        clock.date += 89 * 60
        for _ in 0..<5 { source.last.finish() }
        #expect(session.readingLap == 3 && session.reader?.isAtEnd == false, "a minute is left: one more round")
        clock.date += 2 * 60
        for _ in 0..<5 { source.last.finish() }
        #expect(session.reader?.isAtEnd == true && session.readingLap == 3, "the round is played to its end, then it stops")
    }

    @Test func tillsJagStopparGoesOnAfterThreeRoundsAndStoppaEndsIt() throws {
        let source = MockSource(), timers = A174.Timers(), clock = A174.Clock()
        let session = A174.session(source, timers, clock)
        session.startReading(A172Notes.drill, saying: .init(repeatMinutes: nil, untilStopped: true)) { A172Notes.audio($0) }
        #expect(session.saying?.untilStopped == true && session.repeatSecondsLeft == 0, "no minutes to count down")
        for round in 1...3 {
            for _ in 0..<5 { source.last.finish() }
            clock.date += 3 * 3_600 // hours pass: there is no time that runs out
            #expect(session.readingLap == round + 1 && session.reader?.isAtEnd == false)
        }
        #expect(source.last.url.lastPathComponent == "n0.mp3" && source.last.isPlaying, "round four, from the beginning")
        // The same presses as ever while it goes round.
        session.press(.short)
        #expect(session.reader?.sentenceIndex == 1) // D335: by sentence
        session.press(.long)
        #expect(session.reader?.isPaused == true)
        session.press(.long)
        #expect(session.reader?.isPaused == false)
        session.stop() // Stoppa
        #expect(session.reader == nil && !session.isActive && session.saying == nil)
    }

    @Test func aBandAtAClockTimeGoesRoundUntilStoppa() async throws {
        let stage = try A174.Stage()
        await stage.band.startRecording()
        let first = try #require(stage.band.stopRecording())
        await stage.band.startRecording()
        stage.band.stopRecording()
        let at = stage.clock.date.addingTimeInterval(120)
        #expect(await stage.band.playLater(.at(at), .untilStopped))
        let wait = try #require(stage.session.wait)
        #expect(wait.until == at && stage.source.made.isEmpty)
        #expect(wait.showsClock, "the Lock Screen says the clock time")
        #expect(RepetitionSession.waitingNowPlaying(wait, now: stage.clock.date).title
                == SayBandText.starts(at: at, now: stage.clock.date, clock: true))
        #expect(RepetitionSession.waitingNowPlaying(wait, now: at.addingTimeInterval(-30)).title == "Startar strax")

        stage.clock.date = at
        stage.timers.last.fire()
        for _ in 0..<200 where stage.session.reader == nil { await Task.yield() }
        #expect(stage.session.reader != nil && stage.session.saying?.untilStopped == true)
        for _ in 0..<3 { // three rounds of the two clips
            stage.source.last.finish()
            stage.source.last.finish()
            stage.clock.date += 3_600
        }
        #expect(stage.session.readingLap == 4 && stage.source.last.url.lastPathComponent == first.file, "it goes on")
        #expect(stage.band.playing?.clip == 1 && stage.band.later == nil)
        stage.session.remote(.next)
        #expect(stage.band.playing?.clip == 2, "the Lock Screen's buttons step by clip as before")
        stage.model.end() // Stoppa
        #expect(stage.session.reader == nil && stage.band.playing == nil)
    }

    @Test func aLoneTextCanGoRoundUntilStoppaToo() async throws {
        let stage = try A174.Stage()
        try stage.voiced(["Ett."])
        await stage.model.say("Ett.", repeatMinutes: nil, untilStopped: true)
        #expect(stage.session.saying?.untilStopped == true)
        stage.source.last.finish()
        stage.source.last.finish()
        #expect(stage.session.readingLap == 3 && stage.session.reader?.isAtEnd == false)
        stage.model.end()
        #expect(stage.session.reader == nil)
    }
}
