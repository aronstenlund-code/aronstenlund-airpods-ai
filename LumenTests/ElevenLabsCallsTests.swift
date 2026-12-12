import Foundation
import Testing
@testable import Lumen

/// The review of the app's calls to ElevenLabs (Deangelo 2026-12-12, within D313; the same review as D323, for the
/// voice and the speech recognition): (1) sound that exists is used again, (2) Scribe runs only while a listening
/// mode is on, and (3) no sound is asked for before the user's own press.
/// Pretend services only: no network, no ElevenLabs, no model (D180, D323).
@MainActor
@Suite struct ElevenLabsCallsTests {
    private let premiumVoice = VoiceChoice(kind: .elevenLabs, voiceID: "v1", name: "Astrid")

    // MARK: (1) The voice for answers

    private func ahead(_ sentences: [String]) -> AheadAnswer {
        var answer = AheadAnswer(request: ActivationRequest(query: "läs upp dikten", trigger: .auto, language: .swedish),
                                 persona: nil, heardAt: Date())
        for sentence in sentences { answer.record(.sentence(sentence), at: Date()) }
        return answer
    }

    /// The fault this review found: the voice was fetched ahead for a first sentence that is never spoken as it
    /// stands, so it was paid for, never played, and its lines were made once more.
    @Test func theVoiceIsFetchedAheadOnlyForASentenceThatIsSpokenAsItStands() {
        #expect(ahead(["Roten ur hundra är tio."]).firstSpokenSentence == "Roten ur hundra är tio.")
        #expect(ahead(["Rosor är röda\nVioler är blå"]).firstSpokenSentence == nil, "a poem is spoken line by line")
        #expect(ahead(["Källa: runeberg.org"]).firstSpokenSentence == nil, "a source line is shown, never read")
        #expect(ahead([]).firstSpokenSentence == nil)
    }

    @Test func aSentenceFetchedAheadIsAskedForOnce() async {
        let premium = FakeTTSProvider(name: "elevenlabs")
        let speaker = makeTestSpeaker(FakePlaybackService(), premium: premium)
        speaker.settings.voice = premiumVoice

        #expect(speaker.prepare("Roten ur hundra är tio.", language: .swedish))
        #expect(!speaker.prepare("Roten ur hundra är tio.", language: .swedish), "already on its way")
        #expect(!speaker.prepare("  Roten ur hundra är tio. ", language: .swedish), "the same words")
        #expect(await waitUntil { premium.synthesizeCalls.count == 1 })
        try? await Task.sleep(for: .milliseconds(50))
        #expect(premium.synthesizeCalls == ["Roten ur hundra är tio."])
    }

    @Test func nothingGoesToTheVoiceServiceWhenAnswersAreNotSpoken() async {
        let apple = FakeTTSProvider(name: "apple")
        let premium = FakeTTSProvider(name: "elevenlabs")
        let speaker = makeTestSpeaker(FakePlaybackService(), apple: apple, premium: premium)
        speaker.settings.voice = premiumVoice
        speaker.settings.speakAnswers = false

        speaker.enqueue("Roten ur hundra är tio.", language: .swedish)
        #expect(!speaker.prepare("Roten ur hundra är tio.", language: .swedish))
        speaker.announce("Jag kan inte svara just nu.", language: .swedish)
        try? await Task.sleep(for: .milliseconds(100))
        #expect(premium.calls.isEmpty && premium.synthesizeCalls.isEmpty && apple.calls.isEmpty)
    }

    @Test func withThePhonesVoiceChosenNothingGoesToTheVoiceService() async {
        let apple = FakeTTSProvider(name: "apple")
        let premium = FakeTTSProvider(name: "elevenlabs")
        let speaker = makeTestSpeaker(FakePlaybackService(), apple: apple, premium: premium)
        speaker.settings.voice = VoiceChoice(kind: .apple, voiceID: "com.apple.voice.enhanced.sv-SE.Alva", name: "Apple · Alva")

        #expect(!speaker.prepare("Roten ur hundra är tio.", language: .swedish))
        speaker.enqueue("Roten ur hundra är tio.", language: .swedish)
        #expect(await waitUntil { speaker.spokenCount == 1 })
        #expect(premium.calls.isEmpty && premium.synthesizeCalls.isEmpty)
        #expect(apple.calls.count == 1)
    }

    @Test func theAppsOwnMessagesAreReadByThePhone() async {
        let apple = FakeTTSProvider(name: "apple")
        let premium = FakeTTSProvider(name: "elevenlabs")
        let speaker = makeTestSpeaker(FakePlaybackService(), apple: apple, premium: premium)
        speaker.settings.voice = premiumVoice

        speaker.announce("Jag kan inte svara just nu.", language: .swedish)
        #expect(await waitUntil { speaker.spokenCount == 1 })
        #expect(premium.calls.isEmpty && premium.synthesizeCalls.isEmpty)
        #expect(apple.calls.map(\.text) == ["Jag kan inte svara just nu."])
    }

    // MARK: (1) and (3) The sound of an exam, a text and "Säg i AirPods"

    @Test func soundThatIsOnThePhoneIsNeitherMadeNorFetchedAgain() async throws {
        let (cloud, store, audio, drill) = try A107StartAudioTests().setup()
        await audio.prepare(drill)
        #expect(cloud.startCalls == 0 && audio.made == 0, "saving makes and fetches no sound")

        #expect(await audio.startAudio(drill))
        var started = try #require(store.drill(drill.id))
        for _ in 0..<200 where audio.progress(for: started).ready < 4 {
            try await Task.sleep(for: .milliseconds(5))
            started = try #require(store.drill(drill.id))
        }
        #expect(audio.progress(for: started).ready == 4)
        #expect(audio.made == 4, "two questions: four files, each fetched once")
        let saves = cloud.saves.count

        // The exam is opened again, and Spela is pressed again.
        await audio.prepare(started)
        #expect(await audio.startAudio(started))
        await audio.prepare(try #require(store.drill(drill.id)))
        #expect(cloud.startCalls == 1, "the sound is asked for once")
        #expect(cloud.saves.count == saves, "nothing is sent again")
        #expect(audio.made == 4, "no file is fetched again")
    }

    @Test func anExamThatIsOnlySavedAsksForNoSoundHoweverOftenItIsOpened() async throws {
        let (cloud, store, audio, drill) = try A107StartAudioTests().setup()
        await audio.prepare(drill)
        let saved = try #require(store.drill(drill.id))
        await audio.prepare(saved)
        await audio.prepare(saved)
        #expect(saved.awaitsAudioStart)
        #expect(cloud.startCalls == 0, "no sound before Starta prov or Spela")
        #expect(cloud.saves.allSatisfy { $0["defer_audio"] as? Bool == true && $0["start"] == nil })
        #expect(audio.made == 0)
    }

    // MARK: (2) Scribe

    @MainActor private final class Made {
        var providers: [FakeSTTProvider] = []
        var scribe: [FakeSTTProvider] { providers.filter { $0.engine == .scribe } }
    }

    /// Scribe switched on (the default), and no engine on the phone, so only Scribe can run.
    private func makeRig(foreground: Bool = true) -> (h: ControllerHarness, coordinator: TranscriptionCoordinator, made: Made) {
        let h = ControllerHarness(foreground: foreground)
        let suite = "lumen.tests.elevenlabs.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let settings = STTSettings(defaults: defaults)
        let made = Made()
        let coordinator = TranscriptionCoordinator(controller: h.controller,
                                                   language: LanguageSettings(defaults: defaults, systemLocale: Locale(identifier: "sv_SE")),
                                                   settings: settings,
                                                   probe: { _ in .nothing },
                                                   makeProvider: { locale, engine in
            let provider = FakeSTTProvider(locale: locale, engine: engine)
            made.providers.append(provider)
            return provider
        })
        return (h, coordinator, made)
    }

    private func listening(_ rig: (h: ControllerHarness, coordinator: TranscriptionCoordinator, made: Made)) async -> Bool {
        await rig.h.controller.start()
        return await waitUntil { rig.coordinator.status == .running(.scribe) }
    }

    /// Nothing opens again by itself after Scribe has been closed.
    private func staysClosed(_ rig: (h: ControllerHarness, coordinator: TranscriptionCoordinator, made: Made), sessions: Int = 1) async -> Bool {
        guard await waitUntil({ rig.made.scribe.allSatisfy { $0.stopCalls >= 1 } }) else { return false }
        try? await Task.sleep(for: .milliseconds(150))
        return rig.made.scribe.count == sessions && !rig.coordinator.status.isRunning && !rig.h.controller.isCapturing
    }

    @Test func scribeOpensOnlyWhenListeningIsTurnedOn() async {
        let rig = makeRig()
        try? await Task.sleep(for: .milliseconds(100))
        #expect(rig.made.providers.isEmpty, "nothing before the user's press")
        #expect(rig.coordinator.status == .idle && rig.h.controller.state == .idle)

        #expect(await listening(rig))
        #expect(rig.h.controller.state == .listening, "Scribe runs, and the app says it listens")
        #expect(rig.made.scribe.count == 1 && rig.made.scribe[0].startCalls == 1)
    }

    @Test func scribeClosesWhenListeningIsTurnedOff() async {
        let rig = makeRig()
        #expect(await listening(rig))
        await rig.h.controller.stop()
        #expect(rig.h.controller.state == .idle)
        #expect(await staysClosed(rig))
    }

    @Test func scribeClosesWhenTheUserPauses() async {
        let rig = makeRig()
        #expect(await listening(rig))
        await rig.h.controller.pause()
        #expect(rig.h.controller.state == .paused(.user))
        #expect(await staysClosed(rig))
    }

    @Test func scribeClosesWhenTheAirPodsAreTakenOut() async {
        let rig = makeRig()
        #expect(await listening(rig))
        await rig.h.controller.apply(.outputDeviceLost)
        #expect(rig.h.controller.state == .paused(.outputDeviceLost))
        #expect(await staysClosed(rig))
    }

    @Test func scribeClosesWhenACallComes() async {
        let rig = makeRig()
        #expect(await listening(rig))
        await rig.h.controller.apply(.interruptionBegan)
        #expect(rig.h.controller.state == .paused(.interruption))
        #expect(await staysClosed(rig))
    }

    @Test func scribeClosesWhenListeningFails() async {
        let rig = makeRig()
        #expect(await listening(rig))
        await rig.h.controller.apply(.failed("the microphone was taken"))
        #expect(await staysClosed(rig))
    }

    /// A locked phone, or the app in the background, with no mode on: nothing can turn listening on.
    @Test func scribeNeverOpensFromTheBackground() async {
        let rig = makeRig(foreground: false)
        await rig.h.controller.start()
        try? await Task.sleep(for: .milliseconds(150))
        #expect(rig.made.providers.isEmpty)
        #expect(!rig.h.controller.isCapturing && !rig.coordinator.status.isRunning)
    }
}
