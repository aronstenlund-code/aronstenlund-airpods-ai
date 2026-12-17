import Foundation
import Testing
@testable import Lumen

/// D335 (Aron 2026-12-13: the reading in the ear first): the three largest gaps in the way from one's notes to
/// hearing them, after a walk through the whole flow.
/// 1. A fast start: the phone's own share of the wait for the first sound (the server was asked every 3 s, a text
///    was silent until all its parts were fetched, the answer to Spela was not used, the reader looked once a second).
/// 2. Going on where one stopped: from the sentence, also in the first stycke and in notes that are one stycke.
/// 3. The presses in notes of one stycke: by sentence, so two presses do not end the whole text.
/// A pretend server, pretend players and hand-fired timers; no sound, no model, 0 ElevenLabs (D180, D323).
@MainActor
@Suite struct D335ReadAloudTests {
    typealias MockSource = A78RepetitionTests.MockSource
    typealias MockTimer = A78RepetitionTests.MockTimer

    // MARK: A pretend server for a text

    @MainActor final class TextCloud: DrillCloudSyncing {
        var items: [DrillItem] = []
        /// How many parts the server has made the sound of.
        var done = 0
        /// The server makes one more part at this status call (1-based), when set.
        var makesOneAtStatus: Int?
        var started = true
        var statusCalls = 0
        var startCalls = 0
        var saveStartingCalls = 0
        var downloads: [String] = []
        /// A file whose download waits until this is cleared.
        var held: String?
        /// The `wait_ms` of every status call that asked the server to hold its answer (Kevin, D335).
        var waits: [Int] = []
        /// Run when the server is asked to hold its answer (a test lets time pass here).
        var whileHolding: (@MainActor () -> Void)?
        /// D340: what the server answers Spela with instead of starting, when set.
        var startFails: DrillCloudError?

        func view() -> DrillCloudView {
            var info = DrillCloudView.Info(id: "srv-1", title: "Anteckningar", subject: "", grade: "", covers: "",
                                           long_words: nil, shared_from: nil)
            info.kind = "text"
            info.audio_started = started
            info.said = true
            let missing = DrillCloudView.File(status: "missing", url: nil, duration_ms: nil, short_end_ms: nil)
            let made = min(done, items.count)
            return DrillCloudView(drill: info, items: items.enumerated().map { i, item in
                let text: DrillCloudView.File = i < made
                    ? .init(status: "done", url: "https://x.supabase.co/storage/v1/object/sign/drill_audio/ab/p\(i).mp3?t=1",
                            duration_ms: 3000, short_end_ms: nil, sentences: [[0, 3000]])
                    : .init(status: "pending", url: nil, duration_ms: nil, short_end_ms: nil)
                return DrillCloudView.Item(id: "i\(i)", position: i, question: "", short: "", long: item.long,
                                           audio: .init(question: missing, long: missing, text: text),
                                           part: "para", sentences: [item.long])
            }, audio: .init(done: made, total: items.count, failed: 0))
        }

        func save(_ drill: Drill) async throws(DrillCloudError) -> DrillCloudView {
            items = drill.items
            return view()
        }

        func saveStarting(_ drill: Drill) async throws(DrillCloudError) -> DrillCloudView? {
            saveStartingCalls += 1
            if let startFails { throw startFails }
            items = drill.items
            started = true
            return view()
        }

        func start(id: String) async throws(DrillCloudError) -> DrillCloudView {
            startCalls += 1
            if let startFails { throw startFails }
            started = true
            return view()
        }

        func status(id: String) async throws(DrillCloudError) -> DrillCloudView {
            statusCalls += 1
            if statusCalls == makesOneAtStatus { done += 1 }
            return view()
        }

        func status(id: String, waitMs: Int) async throws(DrillCloudError) -> DrillCloudView {
            waits.append(waitMs)
            whileHolding?()
            return try await status(id: id)
        }

        func download(_ url: URL) async throws(DrillCloudError) -> Data {
            let name = url.lastPathComponent
            downloads.append(name)
            while held == name { try? await Task.sleep(for: .milliseconds(2)) }
            return Data([1, 2, 3])
        }

        func list() async throws(DrillCloudError) -> [DrillCloudListEntry] { [] }
        func delete(id: String) async throws(DrillCloudError) {}
        func share(id: String) async throws(DrillCloudError) -> DrillShareLink { throw DrillCloudError.offline("test") }
        func importShared(code: String) async throws(DrillCloudError) -> DrillCloudView { throw DrillCloudError.offline("test") }
    }

    /// Notes of three parts, saved on the phone: `started` = their sound is asked for (it is followed with `status`).
    private func notes(started: Bool) -> Drill {
        var drill = Drill.text(title: "Anteckningar", summary: DrillSummary(subject: "", grade: "", covers: ""),
                               parts: ["Växter gör socker.", "De behöver ljus.", "Syret släpps ut."].map { DrillItem.textPart($0, part: .para) })
        drill.said = true
        if started {
            drill.serverID = "srv-1"
            drill.audioStarted = nil
        } else {
            drill.audioStarted = false
        }
        return drill
    }

    private func rig(started: Bool = true, poll: Duration = .seconds(30), eager: Duration = .milliseconds(5),
                     eagerPolls: Int = 30) throws -> (CloudDrillAudio, DrillStore, TextCloud, Drill) {
        let folder = try A79A81RepetitionTests.folder("d335")
        let store = DrillStore(url: folder.appendingPathComponent("drills.json"))
        let cloud = TextCloud()
        let audio = CloudDrillAudio(cloud: cloud, store: store, folder: folder, pollInterval: poll, maxPolls: 400,
                                    eagerPollInterval: eager, eagerPolls: eagerPolls)
        let drill = notes(started: started)
        store.save(drill)
        cloud.items = drill.items
        cloud.started = started
        return (audio, store, cloud, drill)
    }

    private func wait(_ seconds: Double = 3, until done: @MainActor () -> Bool) async {
        for _ in 0..<Int(seconds * 200) where !done() { try? await Task.sleep(for: .milliseconds(5)) }
    }

    // MARK: 1. A fast start

    /// Before: the parts were kept with the text only when all that were done had been fetched, so a text whose
    /// sound was ready on the server was silent until the last file was here.
    @Test func theFirstPartCanPlayWhileTheRestIsStillFetched() async throws {
        let (audio, store, cloud, drill) = try rig()
        cloud.done = 3
        cloud.held = "p1.mp3" // the second file is slow
        let follow = Task { await audio.prepare(drill) }
        await wait { cloud.downloads.count == 2 }
        let now = try #require(store.drill(drill.id))
        #expect(audio.reading(for: now, part: 0) != nil, "the first part can be read while the second is on its way")
        #expect(audio.reading(for: now, part: 1) == nil)
        cloud.held = nil
        await follow.value
        let all = try #require(store.drill(drill.id))
        #expect((0..<3).allSatisfy { audio.reading(for: all, part: $0) != nil })
        #expect(cloud.downloads == ["p0.mp3", "p1.mp3", "p2.mp3"], "each file once")
    }

    /// Before: the answer to Spela said the sound was done, and the server was asked once more before it was fetched.
    @Test func theAnswerToSpelaIsUsedWithoutAskingAgain() async throws {
        let (audio, store, cloud, drill) = try rig(started: false)
        cloud.done = 3 // the same words were read before: the server has the sound already
        #expect(await audio.startAudio(drill))
        await wait { audio.progress(for: store.drill(drill.id) ?? drill).ready == 3 }
        let fetched = try #require(store.drill(drill.id))
        #expect(audio.reading(for: fetched, part: 0) != nil && audio.progress(for: fetched).ready == 3)
        #expect(cloud.saveStartingCalls == 1 && cloud.startCalls == 0 && cloud.statusCalls == 0,
                "one call to the server: saved, started and what was done fetched from its answer")
    }

    /// Before: the next question to the server came after 3 s whoever waited.
    @Test func whileSomeoneWaitsTheServerIsAskedAgainSoon() async throws {
        let (audio, store, cloud, drill) = try rig() // the usual pace is 30 s in this test
        cloud.makesOneAtStatus = 3
        let at = Date()
        audio.now = { at } // the wait stays fresh: the reader says it again several times a second
        audio.listenerWaits(for: drill)
        let follow = Task { await audio.prepare(drill) }
        await wait { audio.reading(for: store.drill(drill.id) ?? drill, part: 0) != nil }
        #expect(audio.reading(for: store.drill(drill.id) ?? drill, part: 0) != nil, "the first part came within seconds, not after a minute")
        #expect(cloud.statusCalls >= 3)
        follow.cancel()
        await follow.value
    }

    @Test func withNobodyWaitingTheServerIsAskedAtTheUsualPace() async throws {
        let (audio, _, cloud, drill) = try rig()
        let follow = Task { await audio.prepare(drill) }
        await wait { cloud.statusCalls == 1 }
        try await Task.sleep(for: .milliseconds(150))
        #expect(cloud.statusCalls == 1, "sound that is followed in the background is not hurried")
        #expect(cloud.waits.isEmpty, "and the server is not asked to hold its answer")
        follow.cancel()
        await follow.value
    }

    @Test func aWaitThatIsOverIsNotHurriedFor() async throws {
        let (audio, _, cloud, drill) = try rig()
        let clock = Clock()
        audio.now = { clock.at }
        audio.listenerWaits(for: drill)
        clock.at += CloudDrillAudio.waitCounts + 1 // the player was closed: nobody has waited for a while
        let follow = Task { await audio.prepare(drill) }
        await wait { cloud.statusCalls == 1 }
        try await Task.sleep(for: .milliseconds(150))
        #expect(cloud.statusCalls == 1)
        follow.cancel()
        await follow.value
    }

    @Test func theHurryHasAnEnd() async throws {
        let (audio, _, cloud, drill) = try rig(eagerPolls: 2)
        let at = Date()
        audio.now = { at }
        audio.listenerWaits(for: drill)
        let follow = Task { await audio.prepare(drill) }
        await wait { cloud.statusCalls == 3 }
        try await Task.sleep(for: .milliseconds(150))
        #expect(cloud.statusCalls == 3, "two quick questions, then the usual pace")
        follow.cancel()
        await follow.value
    }

    // MARK: The server holds its answer until the next file is done (Kevin's `wait_ms`)

    @Test func whileSomeoneWaitsTheServerIsAskedToHoldItsAnswer() async throws {
        let (audio, _, cloud, drill) = try rig()
        let at = Date()
        audio.now = { at }
        audio.listenerWaits(for: drill)
        let follow = Task { await audio.prepare(drill) }
        await wait { cloud.statusCalls >= 1 }
        #expect(cloud.waits.first == CloudDrillAudio.serverHoldsMs)
        follow.cancel()
        await follow.value
    }

    /// The answer to Spela had no sound yet: the server is asked at once (it holds the answer until the first file
    /// is done), not after the pause between two questions.
    @Test func afterSpelaTheServerIsAskedAtOnceForTheFirstFile() async throws {
        let (audio, store, cloud, drill) = try rig(started: false, eager: .seconds(20))
        cloud.makesOneAtStatus = 1
        #expect(await audio.startAudio(drill))
        await wait { audio.reading(for: store.drill(drill.id) ?? drill, part: 0) != nil }
        #expect(audio.reading(for: store.drill(drill.id) ?? drill, part: 0) != nil, "the first part is here long before the pause is over")
        #expect(cloud.saveStartingCalls == 1 && cloud.waits.first == CloudDrillAudio.serverHoldsMs)
        store.delete(drill.id) // the follow ends at its next look
    }

    /// An answer the server held was the wait: the next question is asked at once.
    @Test func anAnswerTheServerHeldIsNotWaitedForAgain() async throws {
        let (audio, store, cloud, drill) = try rig(eager: .seconds(20))
        let clock = Clock()
        audio.now = { clock.at }
        audio.listenerWaits(for: drill)
        cloud.whileHolding = {
            clock.at += 2 // the server held the answer for two seconds
            audio.listenerWaits(for: drill) // and the reader still stands and waits
        }
        cloud.makesOneAtStatus = 3
        let follow = Task { await audio.prepare(drill) }
        await wait { audio.reading(for: store.drill(drill.id) ?? drill, part: 0) != nil }
        #expect(audio.reading(for: store.drill(drill.id) ?? drill, part: 0) != nil, "three held answers in a row, no pause between them")
        #expect(cloud.waits.count >= 3)
        follow.cancel()
        await follow.value
    }

    /// "Ljudet dröjer" counts the time the server held its answers too.
    @Test func theSlowLineCountsTheTimeTheServerHeldItsAnswer() async throws {
        let (audio, _, cloud, drill) = try rig(eager: .seconds(20), eagerPolls: 6)
        audio.slowAfter = .seconds(5)
        let clock = Clock()
        audio.now = { clock.at }
        audio.listenerWaits(for: drill)
        cloud.whileHolding = {
            clock.at += 2
            audio.listenerWaits(for: drill)
        }
        let follow = Task { await audio.prepare(drill) }
        await wait { audio.problem(for: drill) == CloudDrillAudio.slowLine }
        #expect(audio.problem(for: drill) == CloudDrillAudio.slowLine, "within seconds, though the pause between two questions is 20 s here")
        follow.cancel()
        await follow.value
    }

    @Test func theHeldQuestionAsksForAtMostEightSeconds() {
        let body = DrillCloudClient.statusBody(id: "srv-1", waitMs: 60_000)
        #expect(body["action"] as? String == "status" && body["id"] as? String == "srv-1")
        #expect(body["wait_ms"] as? Int == 8000)
        #expect(DrillCloudClient.statusBody(id: "srv-1", waitMs: -5)["wait_ms"] as? Int == 0)
    }

    @MainActor final class Clock {
        var at = Date()
    }

    /// Something a test turns on while a closure looks at it.
    @MainActor final class Flag {
        var on = false
    }

    /// T24 L6 said "Ljudet dröjer" after a number of polls; asked more often, that would have come too early.
    @Test func theSlowLineComesAfterItsTimeNotAfterAFewQuickQuestions() async throws {
        let (audio, _, cloud, drill) = try rig(eagerPolls: 1_000)
        audio.slowAfter = .milliseconds(200) // 40 quick waits of 5 ms
        let at = Date()
        audio.now = { at }
        audio.listenerWaits(for: drill)
        let follow = Task { await audio.prepare(drill) }
        await wait { cloud.statusCalls >= 5 }
        if cloud.statusCalls < 30 {
            #expect(audio.problem(for: drill) != CloudDrillAudio.slowLine, "not after a handful of questions")
        }
        await wait { audio.problem(for: drill) == CloudDrillAudio.slowLine }
        #expect(audio.problem(for: drill) == CloudDrillAudio.slowLine)
        #expect(cloud.statusCalls >= 41, "only when the waits add up to its time")
        follow.cancel()
        await follow.value
    }

    /// Before: a reader that waited for its sound looked for it once a second.
    @Test func theReaderBeginsAsSoonAsItsSoundIsHere() throws {
        let source = MockSource()
        let timer = MockTimer()
        let here = Flag()
        let reader = ReadingPlayer(parts: A172Notes.drill.readingParts, audio: { here.on ? A172Notes.audio($0) : nil },
                                   source: source, timer: timer)
        reader.start()
        #expect(reader.phase == .waitingForAudio && source.made.isEmpty)
        reader.lookForSound()
        #expect(reader.phase == .waitingForAudio && source.made.isEmpty, "nothing to read yet")
        here.on = true
        reader.lookForSound()
        #expect(reader.phase == .reading && source.made.count == 1 && source.last.isPlaying)
        #expect(reader.hasSounded && timer.pending == nil, "the look a second later is not waited for")
        reader.lookForSound()
        #expect(source.made.count == 1, "a text that is read is left alone")
    }

    @Test func aPausedReaderDoesNotBeginByItself() throws {
        let source = MockSource()
        let here = Flag()
        let reader = ReadingPlayer(parts: A172Notes.drill.readingParts, audio: { here.on ? A172Notes.audio($0) : nil },
                                   source: source, timer: MockTimer())
        reader.start()
        reader.handle(.long) // paused while it waits
        here.on = true
        reader.lookForSound()
        #expect(reader.isPaused && source.made.isEmpty)
        reader.handle(.long)
        #expect(!reader.isPaused && source.made.count == 1)
    }

    @Test func theSessionLooksForTheSoundByItself() async throws {
        let source = MockSource()
        let session = A172Notes.session(source)
        let here = Flag()
        session.startReading(A172Notes.drill, saying: .init(repeatMinutes: nil)) { here.on ? A172Notes.audio($0) : nil }
        let reader = try #require(session.reader)
        #expect(reader.phase == .waitingForAudio)
        here.on = true
        await wait { reader.phase == .reading } // no timer is fired by hand
        #expect(reader.phase == .reading && source.made.count == 1)
        session.stop()
    }

    /// The only thing the player knows of the server: it says that it waits.
    @MainActor final class WaitingAudio: DrillAudioProviding {
        var waited: [UUID] = []
        func progress(for drill: Drill) -> (ready: Int, total: Int) { (0, drill.items.count) }
        func prepare(_ drill: Drill) async {}
        func tracks(for drill: Drill) -> [RepetitionTrack]? { nil }
        func track(for drill: Drill, at index: Int) -> RepetitionTrack? { nil }
        func problem(for drill: Drill) -> String? { nil }
        func cue(for drill: Drill) -> URL? { nil }
        func reading(for drill: Drill, part index: Int) -> ReadingAudio? { nil }
        func listenerWaits(for drill: Drill) { waited.append(drill.id) }
    }

    @Test func aPlayerThatStandsStillSaysThatItWaits() async throws {
        let folder = try A79A81RepetitionTests.folder("d335-model")
        let store = DrillStore(url: folder.appendingPathComponent("drills.json"))
        let defaults = try #require(UserDefaults(suiteName: "d335-\(UUID().uuidString)"))
        let session = RepetitionSession(inputs: [], makeSource: { MockSource() }, makeTimer: { MockTimer() }, defaults: defaults,
                                        activatesAudioSession: false)
        let audio = WaitingAudio()
        let model = RepetitionModel(store: store, session: session, maker: MockDrillMaker(), audio: audio,
                                    sharing: DrillShareClient(cloud: nil), remote: RemoteCommandHub(), cloud: nil,
                                    defaults: defaults)
        let drill = notes(started: true)
        store.save(drill)
        await model.read(drill, waitingForSound: true)
        #expect(session.reader?.phase == .waitingForAudio)
        #expect(audio.waited.first == drill.id, "the sound's follower is told at once")
        model.end()
    }

    // MARK: Notes that are one stycke

    /// Oscar (13 dec): every arrived file saved all exams. Now the first file is saved at once and the next ones at
    /// most twice a second.
    @Test func arrivedFilesAreNotSavedOneByOne() async throws {
        let (audio, store, cloud, drill) = try rig()
        audio.keepEvery = .seconds(60)
        cloud.done = 3
        cloud.held = "p2.mp3" // the third file is slow
        let follow = Task { await audio.prepare(drill) }
        await wait { cloud.downloads.count == 3 }
        let now = try #require(store.drill(drill.id))
        #expect(audio.reading(for: now, part: 0) != nil, "the first file is kept at once: the fast start")
        #expect(audio.reading(for: now, part: 1) == nil, "the second came within the wait and is not saved by itself")
        cloud.held = nil
        await follow.value
        let all = try #require(store.drill(drill.id))
        #expect((0..<3).allSatisfy { audio.reading(for: all, part: $0) != nil }, "all of it is saved when the files are here")
    }

    /// What came within the half second is saved when it is over, also while the next file is still on its way.
    @Test func aFileThatCameWithinTheWaitIsSavedWhenTheWaitIsOver() async throws {
        let (audio, store, cloud, drill) = try rig()
        audio.keepEvery = .milliseconds(20)
        cloud.done = 3
        cloud.held = "p2.mp3"
        let follow = Task { await audio.prepare(drill) }
        await wait { cloud.downloads.count == 3 }
        await wait { audio.reading(for: store.drill(drill.id) ?? drill, part: 1) != nil }
        #expect(audio.reading(for: store.drill(drill.id) ?? drill, part: 1) != nil, "the second part can be read while the third is fetched")
        #expect(cloud.held == "p2.mp3")
        cloud.held = nil
        await follow.value
    }

    private var oneStycke: Drill {
        var only = DrillItem.textPart("Ett. Två. Tre. Fyra.", part: .para)
        only.sentences = ["Ett.", "Två.", "Tre.", "Fyra."]
        var drill = Drill.text(title: "Anteckningar", summary: DrillSummary(subject: "", grade: "", covers: ""), parts: [only])
        drill.said = true
        return drill
    }

    private func oneAudio(_ part: Int) -> ReadingAudio {
        ReadingAudio(url: URL(fileURLWithPath: "/tmp/one.mp3"), times: [0...1, 1...2, 2...3, 3...4])
    }

    // MARK: 2. Going on where one stopped

    /// Before: the place was only kept from the second stycke on, so notes written as one long stycke always began
    /// again from the top.
    @Test func notesOfOneStyckeCanBeGoneOnWith() throws {
        let defaults = try #require(UserDefaults(suiteName: "d335-\(UUID().uuidString)"))
        let drill = oneStycke
        let source = MockSource()
        let session = A172Notes.session(source, defaults: defaults)
        session.startReading(drill, saying: .init(repeatMinutes: nil)) { oneAudio($0) }
        #expect(session.reader?.sections.count == 1)
        source.last.advance(2.5) // in the third sentence
        session.reader?.followSound()
        session.stop() // Stoppa, or the app is closed

        let again = A172Notes.session(MockSource(), defaults: defaults)
        let point = try #require(again.resumePoint(for: drill))
        #expect(point.section == 0 && point.sectionCount == 1 && point.sentence == 2)
        #expect(again.lastResumable(among: [drill])?.drill.id == drill.id, "it is offered under Senaste")
    }

    /// Before: a text went on from the top of the stycke it was left in, however long the stycke.
    @Test func itGoesOnFromTheSentenceNotFromTheTopOfTheStycke() throws {
        let defaults = try #require(UserDefaults(suiteName: "d335-\(UUID().uuidString)"))
        let drill = oneStycke
        ReadingProgress.save(drill.id, sentence: 2, defaults)
        let source = MockSource()
        let session = A172Notes.session(source, defaults: defaults)
        let point = try #require(session.resumePoint(for: drill))
        session.startReading(drill, at: point.sentence, saying: .init(repeatMinutes: nil)) { oneAudio($0) }
        #expect(session.reader?.sentenceIndex == 2)
        #expect(source.last.currentTime == 2 && source.last.isPlaying, "the file begins at the third sentence")
    }

    @Test func aTextLeftInItsFirstSentenceBeginsFromTheBeginning() throws {
        let defaults = try #require(UserDefaults(suiteName: "d335-\(UUID().uuidString)"))
        let drill = oneStycke
        let source = MockSource()
        let session = A172Notes.session(source, defaults: defaults)
        session.startReading(drill, saying: .init(repeatMinutes: nil)) { oneAudio($0) }
        source.last.advance(0.5)
        session.reader?.followSound()
        session.stop()
        #expect(session.resumePoint(for: drill) == nil && session.lastResumable(among: [drill]) == nil)
    }

    @Test func aTextReadToItsEndBeginsFromTheBeginning() throws {
        let defaults = try #require(UserDefaults(suiteName: "d335-\(UUID().uuidString)"))
        let drill = oneStycke
        let source = MockSource()
        let session = A172Notes.session(source, defaults: defaults)
        session.startReading(drill, saying: .init(repeatMinutes: nil)) { oneAudio($0) }
        source.last.advance(3.5)
        session.reader?.followSound()
        source.last.finish()
        #expect(session.reader?.isAtEnd == true && session.resumePoint(for: drill) == nil)
    }

    /// The notes of `oneStycke` (the same text, so the same id) with other sentences: what a change in the text gives.
    private func changed(_ drill: Drill, to sentences: [String]) -> Drill {
        var drill = drill
        drill.items[0].long = sentences.joined(separator: " ")
        drill.items[0].sentences = sentences
        return drill
    }

    /// The place left in the third sentence ("Tre.") of `drill`, as the player saves it.
    private func leftInTheThirdSentence(_ drill: Drill, _ defaults: UserDefaults) {
        let source = MockSource()
        let session = A172Notes.session(source, defaults: defaults)
        session.startReading(drill, saying: .init(repeatMinutes: nil)) { oneAudio($0) }
        source.last.advance(2.5)
        session.reader?.followSound()
        session.stop()
    }

    /// Oscar (13 dec): the place was a number only, so after a sentence was added above it the text went on at the
    /// sentence before the one that was being read.
    @Test func aSentenceAddedAboveThePlaceDoesNotMoveIt() throws {
        let defaults = try #require(UserDefaults(suiteName: "d335-\(UUID().uuidString)"))
        let drill = oneStycke
        leftInTheThirdSentence(drill, defaults)
        #expect(ReadingProgress.load(drill.id, defaults)?.text == "Tre.", "the sentence's words are kept with its number")
        let longer = changed(drill, to: ["Noll.", "Ett.", "Två.", "Tre.", "Fyra."])
        let again = A172Notes.session(MockSource(), defaults: defaults)
        #expect(again.resumePoint(for: longer)?.sentence == 3, "the same sentence, one further down now")
        #expect(again.savedSentence(for: longer) == 3)
        #expect(again.resumePoint(for: longer)?.sentenceCount == 5)
    }

    @Test func aSentenceRemovedAboveThePlaceDoesNotMoveIt() throws {
        let defaults = try #require(UserDefaults(suiteName: "d335-\(UUID().uuidString)"))
        let drill = oneStycke
        leftInTheThirdSentence(drill, defaults)
        let shorter = changed(drill, to: ["Två.", "Tre.", "Fyra."])
        #expect(A172Notes.session(MockSource(), defaults: defaults).resumePoint(for: shorter)?.sentence == 1)
    }

    /// The sentence itself was rewritten or taken away: there is no place to go on from, and the text begins from
    /// its beginning instead of in the middle of something else.
    @Test func aPlaceWhoseSentenceIsGoneIsNotOffered() throws {
        let defaults = try #require(UserDefaults(suiteName: "d335-\(UUID().uuidString)"))
        let drill = oneStycke
        leftInTheThirdSentence(drill, defaults)
        let other = changed(drill, to: ["Ett.", "Två.", "Något helt annat.", "Fyra."])
        let again = A172Notes.session(MockSource(), defaults: defaults)
        #expect(again.resumePoint(for: other) == nil && again.savedSentence(for: other) == nil)
        #expect(again.lastResumable(among: [other]) == nil)
    }

    @Test func aSentenceThatIsSaidTwiceIsFoundNearestItsPlace() {
        let place = ReadingProgress(sentence: 3, savedAt: Date(), text: "Ja.")
        #expect(place.place(in: ["Ja.", "Nej.", "Kanske.", "Ja.", "Slut."]) == 3, "its own number when the words are there")
        #expect(place.place(in: ["Ja.", "Nej.", "Kanske.", "Vet inte.", "Ja.", "Slut."]) == 4, "the nearest one")
        #expect(place.place(in: ["Nej."]) == nil)
        // A place saved before the words were kept is its number, as before.
        let old = ReadingProgress(sentence: 2, savedAt: Date())
        #expect(old.place(in: ["Ett.", "Två.", "Tre."]) == 2 && old.place(in: ["Ett.", "Två."]) == nil)
    }

    /// Kelly Ke111 §11: the same line wherever the place is; the word stycke is not said.
    @Test func theLineToGoOnIsTheSameWhereverThePlaceIs() {
        #expect(NoteText.continueAt(1) == String(localized: "Fortsätt där du slutade"))
        #expect(NoteText.continueAt(3) == NoteText.continueAt(1))
    }

    // MARK: 3. The presses in notes of one stycke

    /// Before: 2 presses were "the next stycke", and with one stycke that was the end of the text: it stopped, and
    /// its place was forgotten. 3 presses read everything again from the top.
    @Test func inNotesOfOneStyckeThePressesStepBySentence() throws {
        let source = MockSource()
        let session = A172Notes.session(source)
        session.startReading(oneStycke, saying: .init(repeatMinutes: nil)) { oneAudio($0) }
        let reader = try #require(session.reader)
        session.press(.short) // 2 presses
        #expect(!reader.isAtEnd && reader.sentenceIndex == 1 && source.last.currentTime == 1, "the next sentence, in the same file")
        session.press(.short)
        #expect(reader.sentenceIndex == 2)
        session.press(.pauseToggle) // 3 presses
        #expect(reader.sentenceIndex == 1 && source.last.currentTime == 1, "the sentence before, not the whole text again")
        #expect(source.made.count == 1)
    }

    @Test func twoPressesByMistakeDoNotLoseThePlace() throws {
        let defaults = try #require(UserDefaults(suiteName: "d335-\(UUID().uuidString)"))
        let drill = oneStycke
        let source = MockSource()
        let session = A172Notes.session(source, defaults: defaults)
        session.startReading(drill, saying: .init(repeatMinutes: nil)) { oneAudio($0) }
        source.last.advance(1.5)
        session.reader?.followSound()
        session.press(.short)
        #expect(session.reader?.isAtEnd == false)
        session.stop()
        #expect(session.resumePoint(for: drill)?.sentence == 2, "the text did not end, and its place is kept")
    }

    @Test func afterTheLastSentenceTheTextEndsAsBefore() throws {
        let source = MockSource()
        let session = A172Notes.session(source)
        session.startReading(oneStycke, saying: .init(repeatMinutes: nil)) { oneAudio($0) }
        for _ in 0..<4 { session.press(.short) }
        #expect(session.reader?.isAtEnd == true)
    }

    /// Kelly Ke111 §11 (replaces Ke98 §5): by sentence also in notes of several stycken.
    @Test func notesOfSeveralStyckenStepBySentenceToo() throws {
        let source = MockSource()
        let session = A172Notes.session(source)
        session.startReading(A172Notes.drill, saying: .init(repeatMinutes: nil)) { A172Notes.audio($0) }
        let reader = try #require(session.reader)
        session.press(.short)
        #expect(reader.sectionIndex == 0 && reader.sentenceIndex == 1, "the next sentence, in the same stycke")
        session.press(.pauseToggle)
        #expect(reader.sentenceIndex == 0, "three presses: the sentence before")
    }
}
