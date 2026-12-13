import Foundation
import Testing
@testable import Lumen

/// D340 (1) and (3). (1): a text whose sound does not come is read on by the phone's own voice from the sentence
/// where it stood, and when not even that can be done one line is said in the ear and the player is paused.
/// (3): three presses go to the sentence before, or to the sentence's own beginning when it has played for more than
/// three seconds. Pretend players, a pretend server, a pretend voice and a clock moved by hand; no sound, no model,
/// 0 ElevenLabs (D180, D323).
@MainActor
@Suite struct D340NoSoundTests {
    typealias MockSource = A78RepetitionTests.MockSource
    typealias MockTimer = A78RepetitionTests.MockTimer

    @MainActor final class Hand {
        var at = Date(timeIntervalSince1970: 1_800_000_000)
        var online = true
    }

    @MainActor final class Spoken: PhoneLineSpeaking {
        var said: [String] = []
        var languages: [String] = []
        func say(_ line: String, language: String) {
            said.append(line)
            languages.append(language)
        }
    }

    /// The sound as the model sees it: which parts have a sound, and whether the phone's own voice can make one.
    @MainActor final class FallingAudio: DrillAudioProviding {
        var sounds: Set<Int> = []
        var phoneCan = true
        var phoneReads = false
        var takeOvers: [Int] = []
        var looks = 0
        var startAnswer = true
        var startDelay: Duration?
        var noContact = false
        var startCalls = 0
        var onStarted: (@MainActor () -> Void)?

        func progress(for drill: Drill) -> (ready: Int, total: Int) { (sounds.count, drill.items.count) }
        func prepare(_ drill: Drill) async {}
        func tracks(for drill: Drill) -> [RepetitionTrack]? { nil }
        func track(for drill: Drill, at index: Int) -> RepetitionTrack? { nil }
        func problem(for drill: Drill) -> String? { phoneReads ? CloudDrillAudio.phoneLine : nil }
        func cue(for drill: Drill) -> URL? { nil }
        func reading(for drill: Drill, part index: Int) -> ReadingAudio? {
            sounds.contains(index) ? ReadingAudio(url: URL(fileURLWithPath: "/tmp/f\(index).mp3"), times: [0...2]) : nil
        }
        func listenerWaits(for drill: Drill) { looks += 1 }
        func phoneTakesOver(_ drill: Drill, from part: Int) async -> Bool {
            takeOvers.append(part)
            guard phoneCan else { return false }
            phoneReads = true
            sounds.formUnion(part..<drill.items.count)
            return true
        }
        func startGotNoContact(_ drill: Drill) -> Bool { noContact }
        func startAudio(_ drill: Drill) async -> Bool {
            startCalls += 1
            if let startDelay { try? await Task.sleep(for: startDelay) }
            if startAnswer { onStarted?() }
            return startAnswer
        }
    }

    @MainActor final class Stage {
        let store: DrillStore
        let session: RepetitionSession
        let model: RepetitionModel
        let audio: FallingAudio
        let spoken: Spoken
        let source: MockSource
        let hand: Hand

        init(fallback: Bool = true) throws {
            let folder = try A79A81RepetitionTests.folder("d340")
            let store = DrillStore(url: folder.appendingPathComponent("drills.json"))
            let defaults = try #require(UserDefaults(suiteName: "d340-\(UUID().uuidString)"))
            let source = MockSource()
            let audio = FallingAudio()
            let spoken = Spoken()
            let hand = Hand()
            let session = RepetitionSession(inputs: [], makeSource: { source }, makeTimer: { MockTimer() }, defaults: defaults,
                                            activatesAudioSession: false)
            let model = RepetitionModel(store: store, session: session, maker: MockDrillMaker(), audio: audio,
                                        sharing: DrillShareClient(cloud: nil), remote: RemoteCommandHub(), cloud: nil,
                                        defaults: defaults)
            model.soundClock = { hand.at }
            model.isOnlineNow = { hand.online }
            if fallback { model.phoneFallback = spoken }
            // The pretend server's yes to Spela: the text's sound is asked for.
            audio.onStarted = {
                for var drill in store.drills where drill.audioStarted == false {
                    drill.audioStarted = nil
                    drill.serverID = "srv-1"
                    store.save(drill)
                }
            }
            self.store = store
            self.session = session
            self.model = model
            self.audio = audio
            self.spoken = spoken
            self.source = source
            self.hand = hand
        }

        /// Notes of three parts of one sentence each. `started`: their sound has been asked for.
        func notes(started: Bool) -> Drill {
            var drill = Drill.text(title: "Anteckningar", summary: DrillSummary(subject: "", grade: "", covers: ""),
                                   parts: ["Växter gör socker.", "De behöver ljus.", "Syret släpps ut."].map { DrillItem.textPart($0, part: .para) })
            drill.said = true
            if started {
                drill.serverID = "srv-1"
                drill.audioStarted = nil
            } else {
                drill.audioStarted = false
            }
            store.save(drill)
            return drill
        }

        /// The text plays its first part, whose sound is here, and then stands at the second, whose sound is not.
        func standingAtTheSecondPart() async throws -> (Drill, ReadingPlayer) {
            let drill = notes(started: true)
            audio.sounds = [0]
            await model.read(drill)
            let reader = try #require(session.reader)
            #expect(reader.phase == .reading)
            source.last.finish()
            #expect(reader.phase == .waitingForAudio && reader.sentenceIndex == 1)
            return (drill, reader)
        }

        /// `seconds` pass while the player looks for its sound every other second.
        func pass(_ seconds: Double) {
            var left = seconds
            while left > 0 {
                let step = min(2, left)
                hand.at += step
                left -= step
                session.reader?.lookForSound()
            }
        }
    }

    private func wait(_ seconds: Double = 3, until done: @MainActor () -> Bool) async {
        for _ in 0..<Int(seconds * 200) where !done() { try? await Task.sleep(for: .milliseconds(5)) }
    }

    // MARK: (1) The sound does not come

    @Test func whenTheSoundDoesNotComeThePhonesVoiceReadsOnFromTheSameSentence() async throws {
        let stage = try Stage()
        let (drill, reader) = try await stage.standingAtTheSecondPart()
        stage.pass(19)
        try? await Task.sleep(for: .milliseconds(20))
        #expect(stage.audio.takeOvers.isEmpty, "a sound may take this long to make; it is still waited for")
        stage.pass(2)
        await wait { stage.audio.takeOvers == [1] }
        #expect(stage.audio.takeOvers == [1], "the part it stands at, not the text from its beginning")
        reader.lookForSound()
        #expect(reader.phase == .reading && reader.sentenceIndex == 1)
        #expect(stage.source.last.url.lastPathComponent == "f1.mp3" && stage.source.last.isPlaying)
        #expect(stage.model.isReadByPhone(drill) && stage.spoken.said.isEmpty && stage.model.soundCouldNotBeMade == nil)
        stage.model.end()
    }

    @Test func withoutANetworkThePhonesVoiceComesAfterAFewSeconds() async throws {
        let stage = try Stage()
        stage.hand.online = false
        _ = try await stage.standingAtTheSecondPart()
        stage.pass(3)
        try? await Task.sleep(for: .milliseconds(20))
        #expect(stage.audio.takeOvers.isEmpty)
        stage.pass(1.5)
        await wait { stage.audio.takeOvers == [1] }
        #expect(stage.audio.takeOvers == [1])
        stage.model.end()
    }

    /// The phone already reads this text (the voice service is out, or it took over earlier): nothing more is
    /// coming from anyone else, so the next part is asked of the phone at once.
    @Test func aTextThePhoneAlreadyReadsIsNotWaitedFor() async throws {
        let stage = try Stage()
        stage.audio.phoneReads = true
        _ = try await stage.standingAtTheSecondPart()
        await wait { stage.audio.takeOvers == [1] }
        #expect(stage.audio.takeOvers == [1])
        stage.model.end()
    }

    @Test func whenThePhoneCannotReadEitherOneLineIsSaidAndThePlayerIsPaused() async throws {
        let stage = try Stage()
        stage.audio.phoneCan = false
        let (drill, reader) = try await stage.standingAtTheSecondPart()
        stage.pass(21)
        await wait { !stage.spoken.said.isEmpty }
        #expect(stage.spoken.said == [String(localized: "Ljudet gick inte att göra. Öppna EarMind.")])
        #expect(reader.isPaused && reader.sentenceIndex == 1, "paused with the place kept; nothing plays silence without end")
        #expect(stage.model.soundCouldNotBeMade == drill.id)
        stage.pass(60)
        try? await Task.sleep(for: .milliseconds(30))
        #expect(stage.spoken.said.count == 1 && stage.audio.takeOvers == [1], "said once, and nothing is tried while it is paused")

        // One press tries again, and this time the phone's voice can.
        stage.audio.phoneCan = true
        stage.session.press(.long)
        #expect(!reader.isPaused && reader.phase == .waitingForAudio)
        stage.pass(21)
        await wait { stage.audio.takeOvers == [1, 1] }
        reader.lookForSound()
        #expect(reader.phase == .reading && stage.spoken.said.count == 1 && stage.model.soundCouldNotBeMade == nil)
        stage.model.end()
    }

    /// Without the app's own voice to fall back on (the mock mode, older tests) a part is waited for as before.
    @Test func withoutAFallbackThePartIsWaitedForAsBefore() async throws {
        let stage = try Stage(fallback: false)
        let (_, reader) = try await stage.standingAtTheSecondPart()
        stage.pass(120)
        try? await Task.sleep(for: .milliseconds(30))
        #expect(stage.audio.takeOvers.isEmpty && stage.spoken.said.isEmpty)
        #expect(reader.phase == .waitingForAudio && !reader.isPaused)
        stage.model.end()
    }

    // MARK: (1) Spela without an answer

    @Test func spelaWithoutContactIsReadByThePhonesVoice() async throws {
        let stage = try Stage()
        let drill = stage.notes(started: false)
        stage.audio.startAnswer = false
        stage.audio.noContact = true
        await stage.model.start(drill)
        let reader = try #require(stage.session.reader)
        await wait { stage.audio.takeOvers == [0] }
        #expect(stage.audio.takeOvers == [0] && stage.audio.startCalls == 1, "nothing was asked for, so nothing is waited for")
        reader.lookForSound()
        #expect(reader.phase == .reading && stage.source.last.url.lastPathComponent == "f0.mp3")
        #expect(stage.spoken.said.isEmpty)
        stage.model.end()
    }

    /// A no from the server (the credits do not cover it, a limit) is not "the sound did not come": nothing is read.
    @Test func aNoFromTheServerIsNotReadByThePhone() async throws {
        let stage = try Stage()
        let drill = stage.notes(started: false)
        stage.audio.startAnswer = false
        await stage.model.start(drill)
        #expect(stage.session.reader == nil && stage.audio.takeOvers.isEmpty && stage.spoken.said.isEmpty)
    }

    @Test func aServerThatIsSlowToAnswerSpelaIsNotWaitedForInSilence() async throws {
        let stage = try Stage()
        let drill = stage.notes(started: false)
        stage.model.startAnswerLimit = .milliseconds(30)
        stage.audio.startDelay = .seconds(4)
        await stage.model.start(drill)
        let reader = try #require(stage.session.reader, "the text has begun though the server has not answered")
        #expect(stage.audio.startCalls == 1)
        await wait { stage.audio.takeOvers == [0] }
        reader.lookForSound()
        #expect(reader.phase == .reading && stage.source.last.url.lastPathComponent == "f0.mp3")
        stage.model.end()
    }

    @Test func aServerThatAnswersIsWaitedForAsBefore() async throws {
        let stage = try Stage()
        let drill = stage.notes(started: false)
        await stage.model.start(drill)
        let reader = try #require(stage.session.reader)
        #expect(reader.phase == .waitingForAudio && stage.store.drill(drill.id)?.awaitsAudioStart == false)
        stage.pass(10)
        try? await Task.sleep(for: .milliseconds(30))
        #expect(stage.audio.takeOvers.isEmpty, "its sound is being made; ten seconds is not long")
        stage.model.end()
    }

    /// The phone's voice must come before the card gives up and says "Försök igen".
    @Test func thePhonesVoiceComesBeforeTheCardGivesUp() {
        for chars in [0, 80, 800, 5_000, 40_000] {
            let phone = NoSoundText.wait(asked: true, phoneReads: false, online: true, chars: chars)
            #expect(Duration.seconds(phone) < SayText.giveUpAfter(waitingForChars: chars))
            #expect(phone >= 20, "never before a sound has had its time to be made")
        }
        #expect(NoSoundText.wait(asked: false, phoneReads: false, online: true, chars: 800) == 0)
        #expect(NoSoundText.wait(asked: true, phoneReads: true, online: true, chars: 800) == 0)
        #expect(NoSoundText.wait(asked: true, phoneReads: false, online: false, chars: 40_000) == NoSoundText.offline)
        let cardGivesUp: Duration = SayText.giveUpAfter
        #expect(NoSoundText.startAnswer < cardGivesUp, "the wait for the server's answer to Spela, likewise")
    }

    // MARK: (1) The server's sound and the phone's

    private func cloudRig() throws -> (CloudDrillAudio, DrillStore, D335ReadAloudTests.TextCloud, DeviceVoiceDrillAudio, Drill) {
        let folder = try A79A81RepetitionTests.folder("d340-cloud")
        let store = DrillStore(url: folder.appendingPathComponent("drills.json"))
        let cloud = D335ReadAloudTests.TextCloud()
        let audio = CloudDrillAudio(cloud: cloud, store: store, folder: folder, pollInterval: .milliseconds(20), maxPolls: 400,
                                    eagerPollInterval: .milliseconds(5), eagerPolls: 30)
        let phone = DeviceVoiceDrillAudio(folder: folder.appendingPathComponent("phone", isDirectory: true), language: "sv-SE",
                                          makesSound: false)
        var drill = Drill.text(title: "Anteckningar", summary: DrillSummary(subject: "", grade: "", covers: ""),
                               parts: ["Växter gör socker.", "De behöver ljus.", "Syret släpps ut."].map { DrillItem.textPart($0, part: .para) })
        drill.said = true
        drill.serverID = "srv-1"
        drill.audioStarted = nil
        store.save(drill)
        cloud.items = drill.items
        cloud.started = true
        return (audio, store, cloud, phone, drill)
    }

    @Test func thePhoneReadsOnlyWhatIsMissingAndGivesWayToTheServersSound() async throws {
        let (audio, store, cloud, phone, drill) = try cloudRig()
        #expect(await audio.phoneTakesOver(drill, from: 1) == false, "no phone voice to take over with")
        audio.phoneVoice = { _ in phone }
        cloud.done = 1
        let follow = Task { await audio.prepare(drill) }
        await wait { audio.reading(for: store.drill(drill.id) ?? drill, part: 0) != nil }
        // The phone's voice can make the second part (the test writes its file) but not the third.
        try WAVWriter.write(samples: [Int16](repeating: 0, count: 1_600), sampleRate: 16_000, to: phone.url(text: drill.items[1].long))
        #expect(await audio.phoneTakesOver(drill, from: 1))
        let now = try #require(store.drill(drill.id))
        #expect(audio.reading(for: now, part: 1)?.url == phone.url(text: now.items[1].long))
        #expect(audio.reading(for: now, part: 0)?.url.pathExtension == "mp3", "what the server made is played as it is")
        #expect(audio.problem(for: now) == CloudDrillAudio.phoneLine)
        #expect(audio.progress(for: now).ready == 2 && audio.progress(for: now).total == 3)
        #expect(await audio.phoneTakesOver(now, from: 2) == false, "this part the phone could not make")
        #expect(audio.phoneTookOver.contains(drill.id), "it still reads the part it made")

        cloud.done = 3
        await follow.value
        let all = try #require(store.drill(drill.id))
        #expect(audio.phoneTookOver.isEmpty && audio.problem(for: all) == nil, "all the server's sound is here")
        #expect(audio.reading(for: all, part: 1)?.url.pathExtension == "mp3", "the server's own sound once it has come")
        #expect(cloud.startCalls == 0 && cloud.saveStartingCalls == 0, "taking over asks the server for nothing")
    }

    @Test func noAnswerAtSpelaIsToldFromANo() async throws {
        let (audio, store, cloud, _, started) = try cloudRig()
        var drill = started
        drill.serverID = nil
        drill.audioStarted = false
        store.save(drill)
        cloud.started = false
        cloud.startFails = .offline("test")
        #expect(await audio.startAudio(drill) == false)
        #expect(audio.startGotNoContact(drill), "no network: nothing was asked for")
        cloud.startFails = .refused(status: 402, code: "quota_exceeded", message: "Krediterna räcker inte.")
        #expect(await audio.startAudio(drill) == false)
        #expect(!audio.startGotNoContact(drill), "a no is an answer")
        cloud.startFails = .refused(status: 502, code: "bad_gateway", message: "Servern svarar inte.")
        #expect(await audio.startAudio(drill) == false)
        #expect(audio.startGotNoContact(drill), "a server that is down")
        cloud.startFails = nil
        #expect(await audio.startAudio(drill))
        #expect(!audio.startGotNoContact(drill))
    }

    // MARK: (3) Three presses

    private func longSentences() -> (ReadingPlayer, MockSource) {
        let source = MockSource()
        let parts = [ReadingParagraph(sentences: ["Ett.", "Två.", "Tre."], isHeading: false)]
        let reader = ReadingPlayer(parts: parts, audio: { _ in
            ReadingAudio(url: URL(fileURLWithPath: "/tmp/long.mp3"), times: [0...10, 10...20, 20...30])
        }, source: source, timer: MockTimer())
        reader.start()
        return (reader, source)
    }

    @Test func threePressesEarlyInASentenceGoToTheSentenceBefore() {
        let (reader, source) = longSentences()
        reader.handle(.short)
        let file = source.last
        #expect(reader.sentenceIndex == 1 && file.currentTime == 10)
        file.advance(2.5)
        reader.handle(.pauseToggle)
        #expect(reader.sentenceIndex == 0 && file.currentTime == 0 && file.isPlaying)
    }

    @Test func threePressesLaterInASentenceBeginItAgainAndThenGoBack() {
        let (reader, source) = longSentences()
        reader.handle(.short)
        let file = source.last
        file.advance(3.5)
        reader.handle(.pauseToggle)
        #expect(reader.sentenceIndex == 1 && file.currentTime == 10 && file.isPlaying, "more than 3 s in: the sentence from its beginning")
        reader.handle(.pauseToggle)
        #expect(reader.sentenceIndex == 0 && file.currentTime == 0, "and at once again: the sentence before")
        file.advance(5)
        reader.handle(.pauseToggle)
        #expect(reader.sentenceIndex == 0 && file.currentTime == 0, "the first sentence begins again; there is none before it")
    }

    /// The three seconds are seconds heard: at a faster speed more of the file has passed in them.
    @Test func theThreeSecondsAreCountedAsTheyAreHeard() {
        let (reader, source) = longSentences()
        reader.tempo = 1.5
        reader.handle(.short)
        let file = source.last
        file.advance(4) // 4 s of the file at 1.5× is under 3 s heard
        reader.handle(.pauseToggle)
        #expect(reader.sentenceIndex == 0)
    }

    @Test func whilePausedThreePressesMoveThePlaceTheSameWay() {
        let (reader, source) = longSentences()
        reader.handle(.short)
        source.last.advance(5)
        reader.handle(.long) // paused 5 s into the second sentence
        reader.handle(.pauseToggle)
        #expect(reader.sentenceIndex == 1 && reader.isPaused, "the sentence's own beginning, still paused")
        reader.handle(.pauseToggle)
        #expect(reader.sentenceIndex == 0 && reader.isPaused)
    }
}
