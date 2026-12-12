import Foundation
import Testing
@testable import Lumen

/// D330 (Deangelo, 2026-12-12; Aron's ElevenLabs credits): (1) one of the app's own fixed lines is made once per text
/// and voice, kept in memory and on the disk, and played again from there; (2) the voice sample in Inställningar the
/// same, per voice; (3) while a sentence is spoken the voice is fetched for at most the next two. The voice never
/// changes to the phone's own. Pretend voice services only: nothing here reaches ElevenLabs (D180).
@MainActor
@Suite struct D330VoiceClipTests {
    private let astrid = VoiceChoice(kind: .elevenLabs, voiceID: "v1", name: "Astrid")
    private let bo = VoiceChoice(kind: .elevenLabs, voiceID: "v2", name: "Bo")
    /// A fifth of a second of the pretend voice.
    private let sound = [Int16](repeating: 7, count: 4_800)

    private struct Rig {
        let speaker: Speaker
        let premium: FakeTTSProvider
        let apple: FakeTTSProvider
        let playback: FakePlaybackService
        let clips: VoiceClipStore
    }

    private func makeRig(voice: VoiceChoice, folder: URL? = nil) -> Rig {
        let playback = FakePlaybackService()
        let apple = FakeTTSProvider(name: "apple")
        let premium = FakeTTSProvider(name: "elevenlabs")
        premium.samples = sound
        let settings = freshVoiceSettings()
        settings.voice = voice
        let clips = VoiceClipStore(folder: folder)
        let speaker = Speaker(settings: settings, apple: apple, premium: premium, playback: playback, clips: clips)
        return Rig(speaker: speaker, premium: premium, apple: apple, playback: playback, clips: clips)
    }

    private func tempFolder() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "lumen-clips-\(UUID().uuidString)", directoryHint: .isDirectory)
    }

    private func say(_ line: String, on rig: Rig, kept: Bool = true) async -> Bool {
        rig.speaker.enqueue(line, language: .swedish, kept: kept)
        return await waitUntil { !rig.speaker.hasPendingSpeech }
    }

    // MARK: (1) The app's fixed lines

    @Test func aFixedLineIsMadeOnceAndThenPlayedFromThePhone() async {
        let rig = makeRig(voice: astrid)

        #expect(await say("Pausar.", on: rig))
        #expect(rig.premium.calls.map(\.text) == ["Pausar."], "the first time it comes from the voice service, as before")
        #expect(rig.clips.count == 1)

        #expect(await say("Pausar.", on: rig))
        #expect(await say("Pausar.", on: rig))
        #expect(rig.premium.calls.count == 1, "never asked for again")
        #expect(rig.premium.synthesizeCalls.isEmpty)
        #expect(rig.playback.played == [sound, sound], "the same samples, at the same rate")
        #expect(rig.playback.playedSampleRates == [24_000, 24_000])
        #expect(rig.apple.calls.isEmpty, "the phone's own voice never reads it")
        #expect(rig.speaker.spokenCount == 3)
    }

    @Test func aLineIsKeptPerVoice() async {
        let rig = makeRig(voice: astrid)
        #expect(await say("Pausar.", on: rig))
        rig.speaker.settings.voice = bo
        #expect(await say("Pausar.", on: rig))
        #expect(rig.premium.calls.map(\.voice) == [astrid, bo], "another voice has its own sound")

        #expect(await say("Pausar.", on: rig))
        rig.speaker.settings.voice = astrid
        #expect(await say("Pausar.", on: rig))
        #expect(rig.premium.calls.count == 2)
        #expect(rig.clips.count == 2)
    }

    @Test func aLineIsKeptPerLanguage() async {
        let rig = makeRig(voice: astrid)
        #expect(await say("OK.", on: rig))
        rig.speaker.enqueue("OK.", language: .english, kept: true)
        #expect(await waitUntil { !rig.speaker.hasPendingSpeech })
        #expect(rig.premium.calls.map(\.language) == [.swedish, .english])
    }

    @Test func aKeptLineIsStillThereWhenTheAppStartsAgain() async {
        let folder = tempFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let first = makeRig(voice: astrid, folder: folder)
        #expect(await say("Fortsätter.", on: first))
        #expect(first.premium.calls.count == 1)

        let second = makeRig(voice: astrid, folder: folder) // a new start: nothing in memory
        #expect(await say("Fortsätter.", on: second))
        #expect(second.premium.calls.isEmpty && second.premium.synthesizeCalls.isEmpty)
        #expect(second.playback.played == [sound])
    }

    @Test func anAnswerIsNeverKept() async {
        let rig = makeRig(voice: astrid)
        #expect(await say("Roten ur hundra är tio.", on: rig, kept: false))
        #expect(await say("Roten ur hundra är tio.", on: rig, kept: false))
        #expect(rig.premium.calls.count == 2, "an answer is made every time it is spoken (D48)")
        #expect(rig.clips.count == 0)
        #expect(rig.playback.played.isEmpty)
    }

    @Test func aLineThatWasCutOffIsNotKept() async {
        let rig = makeRig(voice: astrid)
        rig.premium.delay = .milliseconds(300)
        rig.speaker.enqueue("Pausar.", language: .swedish, kept: true)
        #expect(await waitUntil { rig.premium.calls.count == 1 })
        rig.speaker.interrupt()
        try? await Task.sleep(for: .milliseconds(400))
        #expect(rig.clips.count == 0, "half a line is not kept")

        rig.premium.delay = .zero
        #expect(await say("Pausar.", on: rig))
        #expect(rig.premium.calls.count == 2, "so it is made in full the next time")
        #expect(rig.clips.count == 1)
    }

    @Test func aLineTheVoiceServiceCouldNotSayIsNotKept() async {
        let rig = makeRig(voice: astrid)
        rig.premium.error = .network(.offline)
        #expect(await say("Pausar.", on: rig))
        #expect(rig.apple.calls.count == 1, "as before: the phone's voice reads when the voice service cannot")
        #expect(rig.clips.count == 0)
    }

    @Test func withThePhonesVoiceChosenNothingIsKept() async {
        let rig = makeRig(voice: .appleDefault)
        #expect(await say("Pausar.", on: rig))
        #expect(await say("Pausar.", on: rig))
        #expect(rig.apple.calls.count == 2)
        #expect(rig.premium.calls.isEmpty && rig.premium.synthesizeCalls.isEmpty)
        #expect(rig.clips.count == 0)
    }

    @Test func aKeptLineIsPlayedWithTheChosenVoiceWhileTheVoiceServiceIsOut() async {
        let rig = makeRig(voice: astrid)
        #expect(await say("Pausar.", on: rig))
        rig.premium.error = .network(.backend(status: 503, failure: AnswerFailure(code: "tts_quota", message: nil, fallback: true)))
        #expect(await say("Ett svar.", on: rig, kept: false))
        #expect(rig.speaker.isPremiumPaused)
        #expect(rig.apple.calls.map(\.text) == ["Ett svar."])

        #expect(await say("Pausar.", on: rig))
        #expect(rig.playback.played == [sound], "the kept line still sounds as it did")
        #expect(rig.apple.calls.count == 1)
    }

    @Test func aFixedLineFetchedAheadIsKeptToo() async {
        let rig = makeRig(voice: astrid)
        rig.premium.delay = .milliseconds(100)
        rig.speaker.enqueue("Ett svar.", language: .swedish)
        rig.speaker.enqueue("Pausar.", language: .swedish, kept: true)
        #expect(await waitUntil { !rig.speaker.hasPendingSpeech })
        #expect(rig.premium.synthesizeCalls == ["Pausar."])
        #expect(rig.premium.calls.map(\.text) == ["Ett svar."])
        #expect(rig.clips.count == 1)

        #expect(await say("Pausar.", on: rig))
        #expect(rig.premium.synthesizeCalls == ["Pausar."] && rig.premium.calls.count == 1, "nothing more was asked for")
        #expect(rig.playback.played == [sound, sound])
    }

    @Test func aWaitingLineWhoseSoundIsKeptIsNotFetchedAhead() async {
        let rig = makeRig(voice: astrid)
        #expect(await say("Pausar.", on: rig))
        rig.premium.delay = .milliseconds(100)
        rig.speaker.enqueue("Ett svar.", language: .swedish)
        rig.speaker.enqueue("Pausar.", language: .swedish, kept: true)
        #expect(await waitUntil { !rig.speaker.hasPendingSpeech })
        #expect(rig.premium.synthesizeCalls.isEmpty)
        #expect(rig.premium.calls.map(\.text) == ["Pausar.", "Ett svar."])
        #expect(rig.playback.played == [sound])
    }

    // MARK: (1) Which lines the app keeps

    @Test func theAppsOwnLineIsKeptAndTheModelsWordsAreNot() async {
        let h = ControllerHarness()
        let suite = "lumen.tests.d330.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let premium = FakeTTSProvider(name: "elevenlabs")
        premium.samples = sound
        let settings = freshVoiceSettings()
        settings.voice = astrid
        let clips = VoiceClipStore(folder: nil)
        let speaker = Speaker(settings: settings, apple: FakeTTSProvider(name: "apple"), premium: premium, playback: h.playback, clips: clips)
        let model = ListeningModel(controller: h.controller, consent: FakeConsentStore(granted: true),
                                   transcription: makeTestCoordinator(h.controller), activation: makeTestActivation(),
                                   answers: makeTestAnswerEngine(), speaker: speaker,
                                   voices: makeTestVoiceCatalog(), notes: makeTestNotes(), prep: makeTestPrep(),
                                   modeSettings: ModeSettings(defaults: defaults))

        for _ in 0..<2 {
            model.say("Det var sista uppgiften.")
            #expect(await waitUntil { !speaker.hasPendingSpeech })
        }
        #expect(premium.calls.map(\.text) == ["Det var sista uppgiften."], "a fixed line: made once")

        for _ in 0..<2 {
            model.sayReply("Två av tre poäng. Du glömde enheten.")
            #expect(await waitUntil { !speaker.hasPendingSpeech })
        }
        #expect(premium.calls.count == 3, "the model's own words are made each time and never kept (D48)")
        #expect(clips.count == 1)
    }

    // MARK: (2) The voice sample in Inställningar

    @Test func theVoiceSampleIsMadeOncePerVoice() async {
        let rig = makeRig(voice: astrid)
        for voice in [astrid, astrid, bo, bo, astrid] {
            rig.speaker.preview(voice, language: .swedish)
            #expect(await waitUntil { !rig.speaker.hasPendingSpeech })
        }
        #expect(rig.premium.calls.map(\.voice) == [astrid, bo], "one request per voice, however often it is tapped")
        #expect(rig.playback.played.count == 3)
        #expect(rig.apple.calls.isEmpty)
    }

    @Test func theVoiceSampleInTheOtherLanguageIsItsOwn() async {
        let rig = makeRig(voice: astrid)
        for language in [TranscriptionLanguage.swedish, .english, .swedish, .english] {
            rig.speaker.preview(astrid, language: language)
            #expect(await waitUntil { !rig.speaker.hasPendingSpeech })
        }
        #expect(rig.premium.calls.map(\.language) == [.swedish, .english])
    }

    // MARK: (3) At most the next two sentences are fetched ahead

    private let answer = ["Första meningen.", "Andra meningen.", "Tredje meningen.", "Fjärde meningen.", "Femte meningen."]

    @Test func whileASentenceIsSpokenOnlyTheNextTwoAreFetched() async {
        let rig = makeRig(voice: astrid)
        rig.premium.samples = nil
        rig.premium.delay = .milliseconds(400)
        for sentence in answer { rig.speaker.enqueue(sentence, language: .swedish) }

        #expect(await waitUntil { rig.premium.calls.count == 1 && rig.premium.synthesizeCalls.count == 2 })
        #expect(Set(rig.premium.synthesizeCalls) == ["Andra meningen.", "Tredje meningen."])

        rig.speaker.interrupt() // a new question: the rest of the answer is never spoken
        try? await Task.sleep(for: .milliseconds(150))
        #expect(rig.premium.synthesizeCalls.count == 2, "the fourth and fifth were never asked for")
        #expect(rig.premium.calls.count == 1)
    }

    @Test func everySentenceOfAnAnswerIsStillFetchedOnceAsItGoesOn() async {
        let rig = makeRig(voice: astrid)
        rig.premium.samples = nil
        rig.premium.delay = .milliseconds(60)
        for sentence in answer { rig.speaker.enqueue(sentence, language: .swedish) }

        #expect(await waitUntil { rig.premium.calls.count == 5 && !rig.speaker.hasPendingSpeech })
        #expect(rig.premium.synthesizeCalls.sorted() == answer.dropFirst().sorted(), "each following sentence once, none twice")
        #expect(rig.premium.calls.map(\.text) == answer, "and all of it is spoken, in order")
        #expect(rig.apple.calls.isEmpty)
    }

    @Test func theNumberFetchedAheadIsTwo() {
        #expect(Speaker.fetchedAhead == 2)
    }

    // MARK: The store

    @Test func theSoundComesBackFromTheDiskAsItWasWritten() {
        let samples: [Int16] = [0, 1, -1, 257, -258, .max, .min]
        #expect(VoiceClipStore.samples(VoiceClipStore.data(samples)) == samples)
    }

    @Test func theFileNameSaysNothingOfTheText() {
        let name = VoiceClipStore.name(text: "Provet Biologi 2 är sparat.", voice: astrid, language: .swedish)
        #expect(name.count == 64 && name.allSatisfy(\.isHexDigit))
        #expect(name == VoiceClipStore.name(text: "  Provet Biologi 2 är sparat.\n", voice: astrid, language: .swedish))
        #expect(name != VoiceClipStore.name(text: "Provet Biologi 2 är sparat.", voice: bo, language: .swedish))
        #expect(name != VoiceClipStore.name(text: "Provet Biologi 2 är sparat.", voice: astrid, language: .english))
    }

    @Test func onlyWholeClipsInTheVoiceServicesFormatAreKept() {
        let store = VoiceClipStore(folder: nil)
        store.keep([Int16](repeating: 1, count: 100), sampleRate: 24_000, text: "a", voice: astrid, language: .swedish)
        store.keep([Int16](repeating: 1, count: VoiceClipStore.longest + 1), sampleRate: 24_000, text: "b", voice: astrid, language: .swedish)
        store.keep(sound, sampleRate: 22_050, text: "c", voice: astrid, language: .swedish)
        store.keep(sound, sampleRate: 24_000, text: "d", voice: .appleDefault, language: .swedish)
        #expect(store.count == 0)
        store.keep(sound, sampleRate: 24_000, text: "e", voice: astrid, language: .swedish)
        #expect(store.count == 1)
        #expect(store.clip(text: "e", voice: astrid, language: .swedish) == VoiceClipStore.Clip(samples: sound, sampleRate: 24_000))
    }

    @Test func theFolderNeverGrowsPastItsLimits() {
        let byCount = tempFolder()
        let byBytes = tempFolder()
        defer {
            try? FileManager.default.removeItem(at: byCount)
            try? FileManager.default.removeItem(at: byBytes)
        }
        let few = VoiceClipStore(folder: byCount, limit: 2)
        for text in ["a", "b", "c", "d"] { few.keep(sound, sampleRate: 24_000, text: text, voice: astrid, language: .swedish) }
        #expect(few.count == 2)

        let small = VoiceClipStore(folder: byBytes, byteLimit: sound.count * 2 * 3) // room for three
        for text in ["a", "b", "c", "d", "e"] { small.keep(sound, sampleRate: 24_000, text: text, voice: astrid, language: .swedish) }
        #expect(small.count == 3)
    }
}
