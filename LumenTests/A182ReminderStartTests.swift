import Foundation
import Testing
@testable import Lumen

/// A182 (D298): the silent wait only when the start is at most 60 minutes away. Further away the reminder is set at
/// the time itself: a tap on it plays the band, and no silence plays in the background meanwhile (App Store 2.5.4,
/// and the battery over a night). The pretend reminders and the mock player only; 0 ElevenLabs (D180).
@MainActor
@Suite struct A182ReminderStartTests {
    private func rig() throws -> A174.Rig {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        return rig
    }

    @Test func fiftyNineMinutesAwayIsTheSilentWait() async throws {
        let rig = try rig()
        let at = rig.clock.date.addingTimeInterval(59 * 60)
        #expect(!rig.band.startsByReminder(.at(at)))
        #expect(await rig.band.playLater(.at(at), .once))
        #expect(rig.waits.count == 1 && rig.waits[0].until == at, "the wait in the player, as before")
        #expect(rig.band.later?.startsByReminder == false)
        #expect(rig.reminders.scheduled == [at.addingTimeInterval(SayBandModel.reminderDelay)], "the reminder only as the way back")

        // "Om en timme" is exactly an hour: the silent wait.
        #expect(!rig.band.startsByReminder(.inAnHour) && !rig.band.startsByReminder(.now))
        #expect(await rig.band.playLater(.inAnHour, .once))
        #expect(rig.waits.count == 2 && rig.band.later?.startsByReminder == false)
        #expect(!SayLater.startsByReminder(at: rig.clock.date.addingTimeInterval(3_600), now: rig.clock.date))
    }

    @Test func sixtyOneMinutesAwayIsTheReminderAtTheTimeAndNoSilence() async throws {
        let rig = try rig()
        let at = rig.clock.date.addingTimeInterval(61 * 60)
        #expect(rig.band.startsByReminder(.at(at)))
        #expect(await rig.band.playLater(.at(at), .quarter))
        #expect(rig.waits.isEmpty, "no wait in the player: no silence in the background")
        #expect(rig.prepared.count == 1, "a text's sound is made now, so the tap plays at once")
        #expect(rig.reminders.scheduled == [at], "the reminder comes at the time itself, not after it")
        #expect(rig.reminders.titles == ["Dags att lyssna · Tryck här, så börjar det i dina AirPods."])
        #expect(rig.band.later?.at == at && rig.band.later?.startsByReminder == true && rig.band.later?.howLong == .quarter)
        #expect(rig.band.later?.showsClock == true && rig.played.isEmpty)
        #expect(SayBandStore(folder: rig.folder).later?.startsByReminder == true, "there after the app was closed")

        // The time comes and the reminder is tapped: the band plays, for the length that was chosen.
        rig.clock.date = at.addingTimeInterval(20)
        #expect(await rig.band.reminderCame(tapped: true) == .playing)
        #expect(rig.playedHowLong == [.quarter] && rig.band.later == nil && rig.store.later == nil && rig.waits.isEmpty)
    }

    @Test func tomorrowAtSevenIsAReminderAndTheAppNeverWaitsWithSilenceForIt() async throws {
        let rig = try rig()
        rig.clock.date = A176.date(1, 22, 0)
        let when = SayWhen.time(hour: 7, minute: 0, after: rig.clock.date, calendar: A176.calendar)
        let at = A176.date(2, 7, 0)
        #expect(when == .at(at) && rig.band.startsByReminder(when))
        #expect(await rig.band.playLater(when, .untilStopped))
        #expect(rig.waits.isEmpty && rig.reminders.scheduled == [at])

        // The app is opened in the night, and again half an hour before: still no silent wait. What was set to
        // start by its reminder starts by its reminder.
        rig.clock.date = A176.date(2, 3, 0)
        await rig.band.cameBack()
        rig.clock.date = A176.date(2, 6, 30)
        await rig.band.cameBack()
        #expect(rig.waits.isEmpty && rig.band.later?.at == at && rig.played.isEmpty)

        // With the app open at the time the band begins by itself: the reminder's time is the start.
        rig.clock.date = at
        await rig.band.reminderCame(tapped: false)
        #expect(rig.playedHowLong == [.untilStopped] && rig.band.later == nil && rig.waits.isEmpty)
    }

    @Test func aTapLongAfterTheTimeStillPlays() async throws {
        let rig = try rig()
        let at = rig.clock.date.addingTimeInterval(5 * 3_600)
        #expect(await rig.band.playLater(.at(at), .hour))
        rig.clock.date = at.addingTimeInterval(2 * 3_600) // the phone lay in a bag
        #expect(await rig.band.reminderCame(tapped: true) == .playing && rig.playedHowLong == [.hour])
    }

    @Test func avbrytTakesTheReminderAway() async throws {
        let rig = try rig()
        let at = rig.clock.date.addingTimeInterval(8 * 3_600)
        #expect(await rig.band.playLater(.at(at), .once))
        rig.band.cancelLater()
        #expect(rig.band.later == nil && rig.store.later == nil && rig.reminders.cancels == 1)
        #expect(SayBandStore(folder: rig.folder).later == nil && rig.waits.isEmpty && rig.played.isEmpty)
        rig.clock.date = at
        await rig.band.cameBack()
        #expect(rig.played.isEmpty, "nothing begins")
    }

    /// The reminder is the only way to a start further away. Without notifications the app says so and sets
    /// nothing, instead of a start that never comes. Within the hour nothing changes: the wait needs no reminder.
    @Test func withoutNotificationsATimeFurtherAwayIsRefusedWithALine() async throws {
        let rig = try rig()
        rig.reminders.allowed = false
        #expect(await rig.band.playLater(.at(rig.clock.date.addingTimeInterval(2 * 3_600)), .once) == false)
        #expect(rig.band.later == nil && rig.waits.isEmpty && rig.band.problem == SayBandText.needsReminders)
        #expect(await rig.band.playLater(.inAnHour, .once))
        #expect(rig.waits.count == 1 && rig.band.problem == nil)
    }

    /// A silent wait for one time is let go when a time further away is chosen instead: one plan at a time.
    @Test func aNewTimeFurtherAwayEndsTheWaitThatWasOn() async throws {
        let rig = try rig()
        #expect(await rig.band.playLater(.inAnHour, .once))
        #expect(rig.waits.count == 1 && rig.waitOver != nil)
        let far = rig.clock.date.addingTimeInterval(3 * 3_600)
        #expect(await rig.band.playLater(.at(far), .once))
        #expect(rig.waitCancels == 1 && rig.waitOver == nil && rig.band.later?.at == far && rig.band.later?.startsByReminder == true)
    }

    /// A plan saved by the app before this (no mark in it): never a silent wait while more than an hour is left.
    @Test func aPlanFromBeforeWaitsWithSilenceOnlyInItsLastHour() async throws {
        let rig = try rig()
        let at = rig.clock.date.addingTimeInterval(5 * 3_600)
        rig.store.set(later: SayLater(at: at, howLong: .once, clock: true))
        await rig.band.cameBack()
        #expect(rig.waits.isEmpty)
        rig.clock.date = at.addingTimeInterval(-30 * 60)
        await rig.band.cameBack()
        #expect(rig.waits.count == 1 && rig.waits[0].until == at)
        let old = try JSONDecoder().decode(SayLater.self, from: Data(#"{"at": 800000000, "clock": true}"#.utf8))
        #expect(!old.startsByReminder && old.byReminder == nil)
    }

    /// Oscar (2026-12-02 09:28): exactly an hour is the silent wait, with a second of slack; beyond it, the reminder.
    @Test func exactlyAnHourIsTheSilentWait() async throws {
        let rig = try rig()
        let now = rig.clock.date
        #expect(!SayLater.startsByReminder(at: now.addingTimeInterval(3_600), now: now))
        #expect(!SayLater.startsByReminder(at: now.addingTimeInterval(3_601), now: now), "a second of slack")
        #expect(SayLater.startsByReminder(at: now.addingTimeInterval(3_602), now: now))
        #expect(await rig.band.playLater(.at(now.addingTimeInterval(3_600)), .once))
        #expect(rig.waits.count == 1 && rig.band.later?.startsByReminder == false)
    }

    /// Oscar (2026-12-02 09:28): from a time further away to one within the hour. The silence begins, and the one
    /// reminder is set anew for the new time.
    @Test func aTimeWithinTheHourTakesTheRemindersPlace() async throws {
        let rig = try rig()
        let far = rig.clock.date.addingTimeInterval(4 * 3_600)
        #expect(await rig.band.playLater(.at(far), .once))
        #expect(rig.waits.isEmpty && rig.reminders.scheduled == [far])
        let near = rig.clock.date.addingTimeInterval(30 * 60)
        #expect(await rig.band.playLater(.at(near), .once))
        #expect(rig.waits.count == 1 && rig.waits[0].until == near)
        #expect(rig.band.later?.at == near && rig.band.later?.startsByReminder == false)
        #expect(rig.reminders.scheduled == [far, near.addingTimeInterval(SayBandModel.reminderDelay)], "the one reminder is set anew")
    }

    @Test func theWordsSayWhichOfTheTwoItIs() {
        let now = A176.date(1, 22, 0), calendar = A176.calendar, sv = A176.swedish
        func line(_ when: SayWhen) -> String? { SayBandText.laterLine(when, now: now, calendar: calendar, locale: sv) }
        #expect(line(.inAnHour) == "Det börjar om en timme. Ha dina AirPods i.")
        #expect(line(.at(A176.date(1, 22, 59))) == "Det börjar 22:59. Ha dina AirPods i.", "within the hour: it begins by itself")
        #expect(line(.at(A176.date(1, 23, 30))) == "Du får en påminnelse 23:30. Tryck på den, så börjar det i dina AirPods.")
        #expect(line(.at(A176.date(2, 7, 0))) == "Du får en påminnelse i morgon 07:00. Tryck på den, så börjar det i dina AirPods.")
        // While it is waited for.
        func waits(_ later: SayLater) -> String { SayBandText.waits(later, now: now, calendar: calendar, locale: sv) }
        #expect(waits(SayLater(at: A176.date(2, 7, 0), howLong: .once, clock: true, byReminder: true)) == "Påminnelse i morgon 07:00")
        #expect(waits(SayLater(at: A176.date(1, 23, 30), howLong: .once, clock: true, byReminder: true)) == "Påminnelse 23:30")
        #expect(waits(SayLater(at: A176.date(1, 22, 30), howLong: .once, clock: true)) == "Startar 22:30")
        #expect(waits(SayLater(at: now.addingTimeInterval(3_600), howLong: .once)) == "Startar om 60 min")
        // No silence plays through a night any more, so only "Tills jag stoppar" is said to draw battery.
        #expect(!SayBandText.saysBattery(.at(A176.date(2, 7, 0)), .once, now: now, calendar: calendar))
        #expect(SayBandText.saysBattery(.at(A176.date(2, 7, 0)), .untilStopped, now: now, calendar: calendar))
        #expect(SayBandText.saysBattery(.now, .untilStopped, now: now, calendar: calendar) && !SayBandText.saysBattery(.inAnHour, .hour, now: now, calendar: calendar))
    }

    /// The whole way, with the real player: nothing is opened and nothing sounds until the reminder is tapped.
    @Test func nothingPlaysAndNothingWaitsInThePlayerUntilTheTap() async throws {
        let stage = try A174.Stage()
        await stage.band.startRecording()
        stage.band.stopRecording()
        let at = stage.clock.date.addingTimeInterval(9 * 3_600)
        #expect(await stage.band.playLater(.at(at), .once))
        #expect(stage.session.wait == nil && !stage.session.isWaiting && !stage.session.isActive, "the player is not started")
        #expect(stage.session.reader == nil && stage.source.made.isEmpty && stage.reminders.scheduled == [at])

        stage.clock.date = at.addingTimeInterval(10)
        #expect(await stage.band.reminderCame(tapped: true) == .playing)
        #expect(stage.session.reader != nil && stage.band.playing?.clip == 1 && stage.source.last.isPlaying)
    }
}
