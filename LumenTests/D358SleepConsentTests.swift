import Foundation
import Testing
@testable import Lumen

/// D358 (Oscar's findings 1 and 3, 2026-12-20): Sov listens all night, so it needs the listening consent like every
/// mode that listens. Without it the consent sheet comes first and the night starts only after "Jag förstår"; the
/// night's own start asks the consent again right before the microphone, and `resume()` keeps the rule itself.
/// No microphone is started in these tests.
@MainActor
@Suite struct D358SleepConsentTests {
    private func model(_ h: ControllerHarness, consent: FakeConsentStore) -> ListeningModel {
        ListeningModel(controller: h.controller, consent: consent, transcription: makeTestCoordinator(h.controller),
                       activation: makeTestActivation(), answers: makeTestAnswerEngine(FakeAnswerProvider(name: "cloud", events: [])),
                       speaker: makeTestSpeaker(h.playback), voices: makeTestVoiceCatalog(), notes: makeTestNotes(), prep: makeTestPrep())
    }

    @Test func sovWithoutTheConsentShowsTheConsentSheetAndStartsNoNight() async {
        let h = ControllerHarness()
        let consent = FakeConsentStore(granted: false)
        let model = model(h, consent: consent)
        await model.startSleep()
        #expect(model.asksForListeningConsent, "the consent sheet, as for the other modes")
        #expect(!model.sleep.isSleeping, "no night, no microphone")
        #expect(h.controller.eventLog.contains { $0.text == "Sleep refused: no consent" })
        #expect(!h.controller.eventLog.contains { $0.text == "Sleep mode started (A49)" })
    }

    @Test func avbrytOnTheSheetStartsNothing() async {
        let h = ControllerHarness()
        let consent = FakeConsentStore(granted: false)
        let model = model(h, consent: consent)
        await model.startSleep()
        model.listeningConsentDeclined()
        try? await Task.sleep(for: .milliseconds(50))
        #expect(!consent.isGranted && !model.sleep.isSleeping && !model.asksForListeningConsent)
    }

    @Test func theNightAsksTheConsentRecordItselfBeforeTheMicrophone() {
        let h = ControllerHarness()
        let consent = FakeConsentStore(granted: false)
        let model = model(h, consent: consent)
        #expect(!model.sleep.mayListen())
        model.sleep.start() // a way that would pass `startSleep()`
        #expect(!model.sleep.isSleeping)
        consent.grant()
        #expect(model.sleep.mayListen(), "the record is read each time, not copied when the app starts")
    }

    @Test func aSleepControllerOfItsOwnNeverListens() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("d358-\(UUID().uuidString)")
        let sleep = SleepController(store: SleepStore(directory: folder))
        #expect(!sleep.mayListen(), "no by default: only the owner that holds the consent says yes")
        sleep.start()
        #expect(!sleep.isSleeping)
    }

    @Test func resumeWithoutTheConsentDoesNotTouchTheMicrophone() async {
        let h = ControllerHarness()
        let model = model(h, consent: FakeConsentStore(granted: false))
        await model.resume()
        #expect(h.controller.eventLog.contains { $0.text == "Resume refused: no consent" })
        #expect(!model.isActiveSession)
    }
}
