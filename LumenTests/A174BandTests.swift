import AVFAudio
import Foundation
import Testing
@testable import Lumen

/// A174 (D280, D281): the band in "Säg i AirPods". Pretend recorder, pretend video, pretend reminders and the mock
/// player: no microphone, no network, no ElevenLabs.
@MainActor
enum A174 {
    typealias MockSource = A78RepetitionTests.MockSource
    typealias MockTimer = A78RepetitionTests.MockTimer

    @MainActor final class Recorder: OwnRecording {
        var elapsed: TimeInterval = 0
        var levelDBFS: Double?
        var onLimit: (@MainActor () -> Void)?
        let fileExtension = "wav"
        var denied = false
        var seconds: TimeInterval = 42
        var cancels = 0
        private var target: URL?

        func start(to url: URL) async throws(OwnRecordingError) {
            if denied { throw .microphoneDenied }
            try? WAVWriter.write(samples: [Int16](repeating: 0, count: 1_600), sampleRate: 16_000, to: url)
            target = url
        }

        func stop() -> TimeInterval? {
            guard target != nil else { return nil }
            target = nil
            return seconds
        }

        func cancel() {
            target = nil
            cancels += 1
        }
    }

    struct Video: VideoSoundExtracting {
        let fileExtension = "wav"
        var seconds: Double = 134
        var poster: Data? = Data([0xFF, 0xD8, 0xFF])
        var fails: VideoSoundError?

        func extract(from video: URL, to sound: URL, progress: @escaping @Sendable (Double) -> Void) async throws -> VideoSound {
            progress(0.5)
            if let fails { throw fails }
            try WAVWriter.write(samples: [Int16](repeating: 0, count: 1_600), sampleRate: 16_000, to: sound)
            return VideoSound(seconds: seconds, poster: poster)
        }
    }

    final class Reminders: SayReminding, @unchecked Sendable {
        private let lock = NSLock()
        private var state = (allowed: true, scheduled: [Date](), titles: [String](), cancels: 0)

        var allowed: Bool {
            get { lock.withLock { state.allowed } }
            set { lock.withLock { state.allowed = newValue } }
        }
        var scheduled: [Date] { lock.withLock { state.scheduled } }
        var titles: [String] { lock.withLock { state.titles } }
        var cancels: Int { lock.withLock { state.cancels } }

        func schedule(at date: Date, title: String, body: String) async -> Bool {
            lock.withLock {
                guard state.allowed else { return false }
                state.scheduled.append(date)
                state.titles.append("\(title) · \(body)")
                return true
            }
        }

        func cancel() { lock.withLock { state.cancels += 1 } }
    }

    @MainActor final class Clock {
        var date = Date(timeIntervalSince1970: 1_800_000_000)
    }

    /// What the wait said when it ended.
    @MainActor final class Box {
        var over: [Bool] = []
    }

    /// Every timer the session has made (the wait's silent timer is one of them).
    @MainActor final class Timers {
        var made: [MockTimer] = []
        var last: MockTimer { made[made.count - 1] }
        func make() -> MockTimer {
            let timer = MockTimer()
            made.append(timer)
            return timer
        }
    }

    /// A session with the mock player, its own clock and timers, and headphones in.
    static func session(_ source: MockSource, _ timers: Timers, _ clock: Clock) -> RepetitionSession {
        let session = RepetitionSession(inputs: [], makeSource: { source }, makeTimer: { timers.make() },
                                        defaults: UserDefaults(suiteName: "a174-\(UUID().uuidString)") ?? .standard,
                                        activatesAudioSession: false)
        session.now = { clock.date }
        session.hasHeadphones = { true }
        return session
    }

    /// The only way to a voice and to the server for sound: counts every time it is asked for anything.
    @MainActor final class CountingAudio: DrillAudioProviding {
        var asked: [String] = []
        func progress(for drill: Drill) -> (ready: Int, total: Int) { asked.append("progress"); return (0, 0) }
        func prepare(_ drill: Drill) async { asked.append("prepare") }
        func tracks(for drill: Drill) -> [RepetitionTrack]? { asked.append("tracks"); return nil }
        func track(for drill: Drill, at index: Int) -> RepetitionTrack? { asked.append("track"); return nil }
        func problem(for drill: Drill) -> String? { asked.append("problem"); return nil }
        func cue(for drill: Drill) -> URL? { asked.append("cue"); return nil }
        func reading(for drill: Drill, part index: Int) -> ReadingAudio? { asked.append("reading"); return nil }
        func startAudio(_ drill: Drill) async -> Bool { asked.append("startAudio"); return true }
        func isStarting(_ drill: Drill) -> Bool { asked.append("isStarting"); return false }
    }

    /// The band's model on its own: a pretend player that says what it was asked to play.
    @MainActor final class Rig {
        let folder: URL
        let store: SayBandStore
        let recorder: Recorder
        let reminders: Reminders
        let source: MockSource
        let clock: Clock
        let band: SayBandModel
        var played: [(clips: [SayClip], minutes: Int?)] = []
        var playedHowLong: [SayHowLong] = []
        var ended = 0
        var answer: SayBandStart = .playing
        var place: (clip: Int, of: Int)?
        /// The player's wait, pretended: what it was asked to wait for, and the way to end it.
        var waits: [(until: Date, name: String)] = []
        var waitClocks: [Bool] = []
        var waitOver: (@MainActor (Bool) -> Void)?
        var waitCancels = 0
        var waitResumes = 0
        var prepared: [[SayClip]] = []
        var prepareAnswer: SayBandStart = .playing
        var busy = false

        init(video: Video = Video(), folder given: URL? = nil) throws {
            let folder = try given ?? A79A81RepetitionTests.folder("a174")
            let store = SayBandStore(folder: folder)
            let recorder = Recorder()
            let reminders = Reminders()
            let source = MockSource()
            let clock = Clock()
            let band = SayBandModel(store: store, recorder: recorder, video: video, reminders: reminders,
                                    makeSource: { source }, activatePlayback: {})
            band.now = { clock.date }
            self.folder = folder
            self.store = store
            self.recorder = recorder
            self.reminders = reminders
            self.source = source
            self.clock = clock
            self.band = band
            band.player = { [unowned self] clips, howLong in
                self.played.append((clips, howLong.repeatMinutes))
                self.playedHowLong.append(howLong)
                return self.answer
            }
            band.playingPlace = { [unowned self] in self.place }
            band.endPlayback = { [unowned self] in self.ended += 1 }
            band.prepare = { [unowned self] clips in
                self.prepared.append(clips)
                return self.prepareAnswer
            }
            band.startWait = { [unowned self] date, name, showsClock, over in
                self.waits.append((date, name))
                self.waitClocks.append(showsClock)
                self.waitOver = over
            }
            band.cancelWait = { [unowned self] in
                self.waitCancels += 1
                self.waitOver = nil
            }
            band.resumeWait = { [unowned self] in self.waitResumes += 1 }
            band.isWaiting = { [unowned self] in self.waitOver != nil }
            band.isBusy = { [unowned self] in self.busy }
        }

        /// The player says the wait is over, and the band's answer to it has run.
        func endWait(begins: Bool) async {
            let over = waitOver
            waitOver = nil
            over?(begins)
            for _ in 0..<50 { await Task.yield() }
        }
    }

    /// The whole way: the band's model on a real `RepetitionModel` with the mock player and the phone's voice (silent).
    @MainActor final class Stage {
        let folder: URL
        let drills: DrillStore
        let source: MockSource
        let session: RepetitionSession
        let voice: DeviceVoiceDrillAudio
        let model: RepetitionModel
        let store: SayBandStore
        let band: SayBandModel
        let clock: Clock
        let timers: Timers
        let reminders: Reminders

        init(audio given: (any DrillAudioProviding)? = nil) throws {
            let folder = try A79A81RepetitionTests.folder("a174")
            let drills = DrillStore(url: folder.appendingPathComponent("drills.json"))
            let defaults = UserDefaults(suiteName: "a174-\(UUID().uuidString)") ?? .standard
            let source = MockSource()
            let clock = Clock()
            let timers = Timers()
            let session = RepetitionSession(inputs: [], makeSource: { source }, makeTimer: { timers.make() }, defaults: defaults,
                                            activatesAudioSession: false)
            session.now = { clock.date }
            session.hasHeadphones = { true }
            let voice = DeviceVoiceDrillAudio(folder: folder, makesSound: false)
            let model = RepetitionModel(store: drills, session: session, maker: MockDrillMaker(), audio: given ?? voice,
                                        sharing: DrillShareClient(cloud: nil), remote: RemoteCommandHub(), cloud: nil,
                                        defaults: defaults)
            let store = SayBandStore(folder: folder.appendingPathComponent("band"))
            let reminders = Reminders()
            let band = SayBandModel(store: store, recorder: Recorder(), video: Video(), reminders: reminders,
                                    makeSource: { source }, activatePlayback: {})
            band.now = { clock.date }
            band.player = { [unowned model, unowned store] clips, howLong in
                await model.playBand(clips, id: store.bandID, repeatMinutes: howLong.repeatMinutes,
                                     untilStopped: howLong.isUntilStopped) { store.url($0) }
            }
            band.playingPlace = { [unowned model] in model.playingBandClip }
            // As the app wires it (`AppContainer`): the wait is the player's own.
            band.prepare = { [unowned model] clips in await model.prepareBand(clips) }
            band.startWait = { [unowned session] date, name, showsClock, over in
                session.waitToBegin(until: date, name: name, showsClock: showsClock, then: over)
            }
            band.cancelWait = { [unowned session] in session.cancelWait() }
            band.resumeWait = { [unowned session] in session.resumeWait() }
            band.isWaiting = { [unowned session] in session.isWaiting }
            band.isBusy = { [unowned session] in session.isActive }
            model.band = band
            self.timers = timers
            self.reminders = reminders
            self.folder = folder
            self.drills = drills
            self.source = source
            self.clock = clock
            self.session = session
            self.voice = voice
            self.model = model
            self.store = store
            self.band = band
        }

        /// The phone's voice has "made" these lines (silent files), so they play at once.
        func voiced(_ lines: [String]) throws {
            for line in lines {
                try WAVWriter.write(samples: [Int16](repeating: 0, count: 1_600), sampleRate: 16_000, to: voice.url(text: line))
            }
        }
    }
}

@MainActor
@Suite struct A174ClipTests {
    @Test func theRowSaysWhatTheClipIs() {
        #expect(SayClip(kind: .recording, file: "a.m4a", seconds: 42).line == "Inspelning 0:42")
        #expect(SayClip(kind: .video, file: "b.m4a", seconds: 134).line == "Video 2:14")
        #expect(SayClip.text("Glosor vecka 12: hund, katt och häst.").line == "Glosor vecka 12: hund, katt och häst.")
        #expect(SayBandText.clock(3_725) == "1:02:05" && SayBandText.clock(0) == "0:00")
        #expect(SayBandText.summary(clips: 3, seconds: 236) == "Ditt band · 3 klipp · ca 4 min")
        #expect(SayBandText.place(2, of: 3) == "Klipp 2 av 3")
        #expect(SayBandText.laterLine == "Det börjar om en timme. Ha dina AirPods i.")
        #expect(SayBandText.startsIn(59 * 60) == "Startar om 59 min" && SayBandText.startsIn(59 * 60 + 1) == "Startar om 60 min")
        #expect(SayBandText.startsIn(61) == "Startar om 2 min" && SayBandText.startsIn(60) == "Startar om 1 min")
        #expect(SayBandText.startsIn(40) == "Startar strax")
    }

    @Test func aTextKeepsItsSoundChoice() {
        let clip = SayClip.text("Hej", sound: SaySound(voiceID: "v1", style: "lugnt"))
        #expect(clip.kind == .text && clip.sound == SaySound(voiceID: "v1", style: "lugnt"))
        #expect(clip.seconds > 0, "about how long, from its characters")
    }

    @Test func theBandIsOnePlayersTextWithTheClipsAsItsStycken() {
        let lines = ["Fotosyntes", "Växter gör socker av ljus."]
        var said = Drill.text(title: "Fotosyntes", summary: DrillSummary(subject: "", grade: "", covers: ""),
                              parts: lines.map { DrillItem.textPart($0, part: .para) })
        said.said = true
        let recording = SayClip(kind: .recording, file: "r.m4a", seconds: 42)
        let text = SayClip.text(lines.joined(separator: "\n"))
        let video = SayClip(kind: .video, file: "v.m4a", seconds: 134)
        let lost = SayClip(kind: .video, seconds: 5) // no file: left out
        let unsaid = SayClip.text("Ingen text sparad") // no said text: left out
        let id = UUID()
        let plan = SayBandPlan.make(id: id, clips: [recording, text, lost, unsaid, video], texts: [text.id: said]) {
            URL(fileURLWithPath: "/band/\($0)")
        }
        #expect(plan.drill.id == id && plan.drill.isText && plan.drill.items.count == 4)
        #expect(plan.starts == [0, 1, 3])
        #expect(plan.titles == ["Inspelning 0:42", "Fotosyntes", "Video 2:14"], "a text is named by its first line")
        #expect(plan.pieces.map(\.clip) == [0, 1, 1, 2])
        #expect(plan.pieces[0].file?.lastPathComponent == "r.m4a" && plan.pieces[0].seconds == 42)
        #expect(plan.pieces[1].drillID == said.id && plan.pieces[1].part == 0 && plan.pieces[2].part == 1)
        #expect(plan.pieces[3].file?.lastPathComponent == "v.m4a")
        let sections = ReadingSections.make(plan.drill.readingParts, starts: plan.starts, titles: plan.titles)
        #expect(sections?.map(\.parts) == [0...0, 1...2, 3...3])
    }
}

@MainActor
@Suite struct A174BandModelTests {
    @Test func theBandIsKeptOnThePhone() async throws {
        let rig = try A174.Rig()
        #expect(rig.band.addText("   \n ") == nil, "no words, no clip")
        let text = try #require(rig.band.addText("Glosor: hund, katt."))
        await rig.band.startRecording()
        let recording = try #require(rig.band.stopRecording())
        #expect(rig.band.clips.map(\.id) == [text.id, recording.id])
        #expect(rig.band.seconds == text.seconds + 42)

        let again = SayBandStore(folder: rig.folder)
        #expect(again.clips == rig.store.clips && again.bandID == rig.store.bandID, "there after the app was closed")
        let kept = try again.audioFolder.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(kept.isExcludedFromBackup == true, "the sound stays on this phone")
    }

    @Test func aRecordingBecomesAClip() async throws {
        let rig = try A174.Rig()
        await rig.band.startRecording()
        #expect(rig.band.isRecording && rig.ended == 1, "what played was ended first")
        let clip = try #require(rig.band.stopRecording())
        #expect(!rig.band.isRecording && clip.kind == .recording && clip.seconds == 42 && clip.line == "Inspelning 0:42")
        let file = try #require(clip.file)
        #expect(FileManager.default.fileExists(atPath: rig.store.url(file).path))
        #expect(rig.band.stopRecording() == nil, "nothing is being recorded")

        rig.recorder.seconds = 0.1
        await rig.band.startRecording()
        #expect(rig.band.stopRecording() == nil && rig.band.clips.count == 1, "too short to keep")
        await rig.band.startRecording()
        rig.band.cancelRecording()
        #expect(!rig.band.isRecording && rig.recorder.cancels == 1 && rig.band.clips.count == 1)
        let files = try FileManager.default.contentsOfDirectory(atPath: rig.store.audioFolder.path)
        #expect(files.count == 1, "only the kept one")
    }

    @Test func withoutTheMicrophoneItSaysSo() async throws {
        let rig = try A174.Rig()
        rig.recorder.denied = true
        await rig.band.startRecording()
        #expect(!rig.band.isRecording && rig.band.clips.isEmpty)
        #expect(rig.band.problem == "EarMind får inte använda mikrofonen. Slå på den i Inställningar › EarMind › Mikrofon.")
    }

    @Test func aVideosSoundBecomesAClipAndTheVideoIsNotKept() async throws {
        let rig = try A174.Rig()
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("picked-\(UUID().uuidString).mov")
        try Data("video".utf8).write(to: copy)
        let clip = try #require(await rig.band.addVideo(from: copy))
        #expect(clip.kind == .video && clip.seconds == 134 && clip.line == "Video 2:14")
        #expect(rig.band.videoProgress == nil && rig.band.problem == nil)
        let file = try #require(clip.file)
        #expect(FileManager.default.fileExists(atPath: rig.store.url(file).path))
        let poster = try #require(rig.band.posterURL(clip))
        #expect(FileManager.default.fileExists(atPath: poster.path), "the first picture, for the card")
        #expect(!FileManager.default.fileExists(atPath: copy.path), "the app's copy of the video is removed")
    }

    @Test func aFileTheUserChoseIsNeverRemoved() async throws {
        let rig = try A174.Rig()
        // A folder that is not the app's temporary one (as a file chosen in Filer).
        let caches = try #require(FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first)
        let own = caches.appendingPathComponent("a174-\(UUID().uuidString).mov")
        try Data("video".utf8).write(to: own)
        defer { try? FileManager.default.removeItem(at: own) }
        #expect(await rig.band.addVideo(from: own) != nil)
        #expect(FileManager.default.fileExists(atPath: own.path))
    }

    @Test func aVideoWithoutSoundSaysSo() async throws {
        let rig = try A174.Rig(video: A174.Video(fails: .noSound))
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("picked-\(UUID().uuidString).mov")
        try Data("video".utf8).write(to: copy)
        #expect(await rig.band.addVideo(from: copy) == nil)
        #expect(rig.band.problem == "Videon har inget ljud. Välj en annan." && rig.band.clips.isEmpty && rig.band.videoProgress == nil)
        let left = try FileManager.default.contentsOfDirectory(atPath: rig.store.audioFolder.path)
        #expect(left.isEmpty, "nothing left behind")

        let broken = try A174.Rig(video: A174.Video(fails: .failed("x")))
        try Data("video".utf8).write(to: copy)
        #expect(await broken.band.addVideo(from: copy) == nil)
        #expect(broken.band.problem == "Det gick inte att ta ut ljudet ur videon. Försök med en annan.")
    }

    @Test func theOrderIsTheUsers() async throws {
        let rig = try A174.Rig()
        let a = try #require(rig.band.addText("Ett"))
        let b = try #require(rig.band.addText("Två"))
        await rig.band.startRecording()
        let c = try #require(rig.band.stopRecording())
        rig.band.move(c.id, by: -1)
        #expect(rig.band.clips.map(\.id) == [a.id, c.id, b.id])
        rig.band.move(a.id, by: -1) // already first
        rig.band.move(b.id, by: 1) // already last
        #expect(rig.band.clips.map(\.id) == [a.id, c.id, b.id])
        rig.band.move(a.id, by: 1)
        #expect(rig.band.clips.map(\.id) == [c.id, a.id, b.id])

        rig.band.remove(c.id)
        #expect(rig.band.clips.map(\.id) == [a.id, b.id])
        let gone = try #require(c.file)
        #expect(!FileManager.default.fileExists(atPath: rig.store.url(gone).path), "its sound goes with it")
        rig.band.clear()
        #expect(rig.band.clips.isEmpty)
    }

    @Test func lyssnaPlaysOneClipOnce() async throws {
        let rig = try A174.Rig()
        let text = try #require(rig.band.addText("Ett"))
        await rig.band.startRecording()
        let clip = try #require(rig.band.stopRecording())
        await rig.band.preview(text.id)
        #expect(rig.band.previewing == nil && rig.source.made.isEmpty, "a text's sound is made at Spela")
        await rig.band.preview(clip.id)
        #expect(rig.band.previewing == clip.id && rig.source.last.isPlaying)
        #expect(rig.source.last.url.lastPathComponent == clip.file)
        rig.source.last.finish()
        #expect(rig.band.previewing == nil)
        await rig.band.preview(clip.id)
        rig.band.stopPreview()
        #expect(rig.band.previewing == nil && rig.source.last.stopped)
    }

    @Test func spelaHandsTheWholeBandOver() async throws {
        let rig = try A174.Rig()
        #expect(await rig.band.play(repeatMinutes: nil) == .empty && rig.played.isEmpty)
        rig.band.addText("Ett")
        rig.band.addText("Två")
        #expect(await rig.band.play(repeatMinutes: 15) == .playing)
        #expect(rig.played.count == 1 && rig.played[0].clips == rig.band.clips && rig.played[0].minutes == 15)
        rig.answer = .refused("Inga krediter kvar.")
        #expect(await rig.band.play(repeatMinutes: nil) == .refused("Inga krediter kvar."))
        #expect(rig.band.problem == "Inga krediter kvar.")
        rig.place = (2, 3)
        #expect(rig.band.playing?.clip == 2 && rig.band.playing?.of == 3)
    }

    @Test func theCostIsTheTextsCost() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        await rig.band.startRecording()
        rig.band.stopRecording()
        rig.band.addText("Två")
        #expect(await rig.band.cost() == nil, "nobody to ask")
        rig.band.costOf = { text, _ in text == "Ett" ? 120 : 30 }
        #expect(await rig.band.cost() == 150, "recordings and video sound are free")
        rig.band.costOf = { _, _ in 0 }
        #expect(await rig.band.cost() == nil)
    }
}

/// D281: "Om en timme" starts when Spela is pressed, waits in the player with silence playing, and begins by itself.
/// Here the band's side of it, with the player's wait pretended; the wait itself is in `A174WaitTests`.
@MainActor
@Suite struct A174LaterTests {
    @Test func omEnTimmeStartsTheWaitAtOnce() async throws {
        let rig = try A174.Rig()
        #expect(await rig.band.playLater(repeatMinutes: 15) == false, "nothing to play")
        rig.band.addText("Ett")
        #expect(await rig.band.playLater(repeatMinutes: 15))
        let at = rig.clock.date.addingTimeInterval(3_600)
        #expect(rig.prepared.count == 1 && rig.prepared[0] == rig.band.clips, "a text's sound is asked for now, not in an hour")
        #expect(rig.waits.count == 1 && rig.waits[0].until == at && rig.waits[0].name == "Ditt band")
        #expect(rig.band.later == SayLater(at: at, repeatMinutes: 15) && rig.played.isEmpty, "nothing is heard yet")
        // The reminder comes a little after the time, so it is only seen if the band did not begin.
        #expect(rig.reminders.scheduled == [at.addingTimeInterval(SayBandModel.reminderDelay)])
        #expect(rig.reminders.titles == ["Dags att lyssna · Tryck här, så börjar det i dina AirPods."])
        #expect(SayBandStore(folder: rig.folder).later == SayLater(at: at, repeatMinutes: 15), "there after the app was closed")
    }

    @Test func whenTheTimeComesTheBandBegins() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        await rig.band.playLater(repeatMinutes: 60)
        rig.clock.date += 3_600
        await rig.endWait(begins: true)
        #expect(rig.played.count == 1 && rig.played[0].minutes == 60 && rig.played[0].clips == rig.band.clips)
        #expect(rig.band.later == nil && rig.store.later == nil && rig.reminders.cancels == 1, "no reminder for what began")
        #expect(rig.waitCancels == 0, "the wait went over into the band; it was not cancelled")
    }

    @Test func itWorksWithoutNotifications() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        rig.reminders.allowed = false
        #expect(await rig.band.playLater(repeatMinutes: nil))
        #expect(rig.waits.count == 1 && rig.band.later != nil && rig.band.problem == nil)
    }

    @Test func aTextWithoutSoundIsSaidAtOnceNotInAnHour() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        rig.prepareAnswer = .refused("Inga krediter kvar.")
        #expect(await rig.band.playLater(repeatMinutes: nil) == false)
        #expect(rig.band.problem == "Inga krediter kvar." && rig.waits.isEmpty && rig.band.later == nil)
    }

    @Test func avbrytEndsTheWait() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        await rig.band.playLater(repeatMinutes: nil)
        rig.band.cancelLater()
        #expect(rig.waitCancels == 1 && rig.reminders.cancels == 1 && rig.band.later == nil && rig.store.later == nil)
        rig.band.cancelLater()
        #expect(rig.waitCancels == 1, "nothing to cancel")
    }

    @Test func theHiddenTwoMinutesIsOnlyInTheTestMode() async throws {
        let rig = try A174.Rig()
        #expect(rig.band.testDelay == nil)
        rig.band.testMode = { true }
        #expect(rig.band.testDelay == 120)
        rig.band.addText("Ett")
        await rig.band.playLater(after: 120, repeatMinutes: nil)
        #expect(rig.waits.last?.until == rig.clock.date.addingTimeInterval(120))
    }

    @Test func spelaNowLetsTheTimeGo() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        await rig.band.playLater(repeatMinutes: nil)
        #expect(await rig.band.play(repeatMinutes: nil) == .playing)
        #expect(rig.store.later == nil && rig.waitCancels == 1, "one thing at a time")
        rig.band.addText("Två")
        await rig.band.playLater(repeatMinutes: nil)
        rig.band.clear()
        #expect(rig.store.later == nil && rig.waitCancels == 2, "no wait for an empty band")
    }

    @Test func aWaitThatWasLostIsTakenUpAgainWhenTheAppOpens() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        await rig.band.playLater(repeatMinutes: 15)
        // The app was closed: a new model on the same folder, with no wait in the player.
        let again = try A174.Rig(folder: rig.folder)
        #expect(again.band.later?.repeatMinutes == 15 && again.waits.isEmpty)
        again.busy = true
        await again.band.cameBack()
        #expect(again.waits.isEmpty, "not over something that plays")
        again.busy = false
        await again.band.cameBack()
        #expect(again.waits.count == 1 && again.waits[0].until == rig.clock.date.addingTimeInterval(3_600))
        await again.band.cameBack()
        #expect(again.waits.count == 1 && again.waitResumes == 1, "a wait that is there only goes on")
    }

    @Test func aRecordingDuringTheWaitGivesTheWaitBackAfterwards() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        await rig.band.playLater(repeatMinutes: nil)
        await rig.band.startRecording() // takes the sound: the player ends what it does, the wait too
        #expect(rig.ended == 1)
        rig.waitOver = nil // as the player does when it is stopped
        rig.band.stopRecording()
        for _ in 0..<50 { await Task.yield() }
        #expect(rig.waits.count == 2 && rig.waits[1].until == rig.waits[0].until, "the same time is waited for again")
    }

    @Test func openedJustAfterTheTimeItBeginsAndLongAfterItDoesNot() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        await rig.band.playLater(repeatMinutes: 15)
        let late = try A174.Rig(folder: rig.folder)
        late.clock.date = rig.clock.date.addingTimeInterval(3_600 + 5 * 60)
        await late.band.cameBack()
        #expect(late.played.count == 1 && late.played[0].minutes == 15 && late.store.later == nil)

        let other = try A174.Rig()
        other.band.addText("Ett")
        await other.band.playLater(repeatMinutes: 15)
        let longAfter = try A174.Rig(folder: other.folder)
        longAfter.clock.date = other.clock.date.addingTimeInterval(3_600 + 16 * 60)
        #expect(longAfter.band.later == nil, "not shown as waited for any more")
        await longAfter.band.cameBack()
        #expect(longAfter.played.isEmpty && longAfter.store.later == nil, "nothing begins by itself that late")
        // The reminder is in the list: a tap on it plays, as long as nothing else of the band plays.
        longAfter.place = (1, 1)
        #expect(await longAfter.band.reminderCame(tapped: true) == .empty)
        longAfter.place = nil
        #expect(await longAfter.band.reminderCame(tapped: true) == .playing && longAfter.played.last?.minutes == 15)
    }

    @Test func theWaitGivenUpLeavesTheReminderToTap() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        await rig.band.playLater(repeatMinutes: 60)
        rig.clock.date += 3_600 + 20 * 60
        await rig.endWait(begins: false) // iOS held the sound past the time (a long call)
        #expect(rig.played.isEmpty && rig.store.later == nil)
        #expect(await rig.band.reminderCame(tapped: false) == .empty && rig.played.isEmpty)
        #expect(await rig.band.reminderCame(tapped: true) == .playing && rig.played.last?.minutes == 60)
    }

    @Test func aTapOnTheReminderPlaysWhatDidNotBegin() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        await rig.band.playLater(repeatMinutes: 60)
        #expect(await rig.band.reminderCame(tapped: true) == .empty && rig.played.isEmpty, "an old reminder, before the new time")
        rig.clock.date += 3_600 + 40
        // iOS had put the app to rest: the wait is still "there" but never fired. The tap plays.
        #expect(await rig.band.reminderCame(tapped: true) == .playing)
        #expect(rig.played.count == 1 && rig.played[0].minutes == 60 && rig.waitCancels == 1 && rig.store.later == nil)
        #expect(await rig.band.reminderCame(tapped: false) == .empty && rig.played.count == 1, "only once")
    }

    @Test func aTapBeforeTheAppIsReadyIsKept() {
        let before = LumenNotifications.playSayLater
        defer {
            LumenNotifications.playSayLater = before
            LumenNotifications.sayLaterTapped = false
        }
        LumenNotifications.playSayLater = nil
        LumenNotifications.sayLaterTapped = false
        LumenNotifications.sayLaterCame(tapped: false)
        #expect(!LumenNotifications.sayLaterTapped, "the app was not open: nothing to begin")
        LumenNotifications.sayLaterCame(tapped: true)
        #expect(LumenNotifications.sayLaterTapped, "the app was started by the tap")
        var came: [Bool] = []
        LumenNotifications.playSayLater = { came.append($0) }
        LumenNotifications.sayLaterCame(tapped: true)
        LumenNotifications.sayLaterCame(tapped: false)
        #expect(came == [true, false])
    }
}

/// D281: the wait itself, in the player's own audio session: silence plays, the Lock Screen counts down, an
/// interruption pauses it while the time goes on, and at the time it goes over into what was asked for.
@MainActor
@Suite struct A174WaitTests {
    typealias MockSource = A78RepetitionTests.MockSource

    private func waiting(_ seconds: TimeInterval = 3_600) -> (RepetitionSession, A174.Timers, A174.Clock, A174.Box) {
        let timers = A174.Timers()
        let clock = A174.Clock()
        let session = A174.session(MockSource(), timers, clock)
        let box = A174.Box()
        session.waitToBegin(until: clock.date.addingTimeInterval(seconds), name: "Ditt band") { box.over.append($0) }
        return (session, timers, clock, box)
    }

    @Test func silencePlaysWhileItWaitsAndTheLockScreenCountsDown() throws {
        let (session, timers, clock, box) = waiting()
        #expect(session.isWaiting && session.waitSecondsLeft == 3_600 && !session.isActive)
        #expect(timers.made.count == 1 && timers.last.pending?.seconds == RepetitionSession.waitTick,
                "the timer is the one that plays silence (D148): the app stays awake with the screen locked")
        var wait = try #require(session.wait)
        var shown = RepetitionSession.waitingNowPlaying(wait, now: clock.date)
        #expect(shown.title == "Startar om 60 min" && shown.artist == "EarMind" && shown.album == "Ditt band")
        #expect(shown.elapsed == 0 && shown.duration == 3_600 && shown.rate == 1, "the Lock Screen's own clock runs")

        clock.date += 61
        timers.last.fire()
        wait = try #require(session.wait)
        shown = RepetitionSession.waitingNowPlaying(wait, now: clock.date)
        #expect(shown.title == "Startar om 59 min" && shown.elapsed == 61)
        #expect(timers.made.count == 1 && timers.last.pending != nil && box.over.isEmpty, "the same silence goes on")

        clock.date += 3_600 - 61 - 5
        timers.last.fire()
        #expect(timers.last.pending?.seconds == 5, "the last tick ends at the time itself")
    }

    @Test func atTheTimeItGoesOverWithTheSessionStillOn() throws {
        let (session, timers, clock, box) = waiting(120)
        clock.date += 120
        timers.last.fire()
        #expect(box.over == [true] && !session.isWaiting)
        #expect(session.isHolding && timers.last.pending?.seconds == RepetitionSession.holdSeconds,
                "the silence goes on until the first sound: the audio session is never off in between")
        // What was asked for starts: the hold ends when it plays.
        session.startReading(A172Notes.drill, saying: .init(repeatMinutes: nil)) { A172Notes.audio($0) }
        #expect(!session.isHolding && session.isActive)
    }

    @Test func anInterruptionPausesTheSilenceAndTheTimeGoesOn() {
        let (session, timers, clock, box) = waiting()
        session.interruption(typeRaw: AVAudioSession.InterruptionType.began.rawValue, optionsRaw: 0)
        #expect(session.waitInterrupted && timers.last.pending == nil && session.isWaiting)
        clock.date += 600 // a ten-minute call
        #expect(session.waitSecondsLeft == 3_000, "the countdown is the clock's, not the silence's")
        session.interruption(typeRaw: AVAudioSession.InterruptionType.ended.rawValue, optionsRaw: 0)
        #expect(!session.waitInterrupted && session.reactivations == 1 && timers.last.pending != nil,
                "the silence goes on, also when iOS does not say shouldResume: the user asked for this wait")
        #expect(box.over.isEmpty)
    }

    @Test func aCallOverTheTimeBeginsWhenItEnds() {
        let (session, _, clock, box) = waiting(120)
        session.interruption(typeRaw: AVAudioSession.InterruptionType.began.rawValue, optionsRaw: 0)
        clock.date += 300
        #expect(box.over.isEmpty, "nothing begins during the call")
        session.interruption(typeRaw: AVAudioSession.InterruptionType.ended.rawValue, optionsRaw: 0)
        #expect(box.over == [true])
    }

    @Test func longAfterTheTimeItIsGivenUp() {
        let (session, _, clock, box) = waiting(120)
        session.interruption(typeRaw: AVAudioSession.InterruptionType.began.rawValue, optionsRaw: 0)
        clock.date += 120 + RepetitionSession.waitLateLimit + 1
        session.resumeWait()
        #expect(box.over == [false] && !session.isWaiting && !session.isHolding)
    }

    @Test func itDoesNotBeginOnTheSpeakerWhenItWasAskedForWithAirPods() throws {
        let (session, timers, clock, box) = waiting(120)
        session.hasHeadphones = { false } // the AirPods were taken out
        clock.date += 120
        timers.last.fire()
        #expect(box.over.isEmpty && session.isWaiting && session.waitsForHeadphones)
        let wait = try #require(session.wait)
        let shown = RepetitionSession.waitingNowPlaying(wait, now: clock.date, waitsForHeadphones: true)
        #expect(shown.title == "Väntar på dina AirPods" && shown.rate == 0)
        session.hasHeadphones = { true }
        clock.date += 40
        timers.last.fire()
        #expect(box.over == [true], "it begins when they are back in")
    }

    @Test func askedForOnTheSpeakerItBeginsOnTheSpeaker() {
        let timers = A174.Timers()
        let clock = A174.Clock()
        let session = A174.session(MockSource(), timers, clock)
        session.hasHeadphones = { false }
        let box = A174.Box()
        session.waitToBegin(until: clock.date.addingTimeInterval(120), name: "Ditt band") { box.over.append($0) }
        clock.date += 120
        timers.last.fire()
        #expect(box.over == [true])
    }

    @Test func aPressWhileItWaitsDoesNothingAndAvbrytEndsIt() {
        let (session, timers, _, box) = waiting()
        session.press(.long)
        session.remote(.pause)
        session.remote(.play)
        #expect(session.isWaiting && timers.last.pending != nil && box.over.isEmpty, "an AirPod taken out sends Pause")
        session.cancelWait()
        #expect(!session.isWaiting && timers.last.pending == nil && box.over.isEmpty && !session.isHolding)
    }

    @Test func startingSomethingElseEndsTheWait() {
        let (session, _, _, box) = waiting()
        session.startReading(A172Notes.drill, saying: .init(repeatMinutes: nil)) { A172Notes.audio($0) }
        #expect(!session.isWaiting && session.isActive && box.over.isEmpty)
        session.stop()
        let (other, timers, _, _) = waiting()
        other.stop()
        #expect(!other.isWaiting && timers.last.pending == nil)
    }
}

/// The whole way through the player: the clips in order, the presses, the Lock Screen, the rounds.
@MainActor
@Suite struct A174PlayTests {
    @Test func theClipsPlayInOrder() async throws {
        let stage = try A174.Stage()
        let lines = ["Fotosyntes", "Växter gör socker av ljus."]
        try stage.voiced(lines)
        await stage.band.startRecording()
        let recording = try #require(stage.band.stopRecording())
        stage.band.addText(lines.joined(separator: "\n"))
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("picked-\(UUID().uuidString).mov")
        try Data("video".utf8).write(to: copy)
        let video = try #require(await stage.band.addVideo(from: copy))

        #expect(await stage.band.play(repeatMinutes: nil) == .playing)
        let reader = try #require(stage.session.reader)
        #expect(reader.sections.count == 3 && reader.wholeParts == [0, 3], "the recording and the video are whole clips")
        #expect(stage.source.last.url.lastPathComponent == recording.file, "the recording first")
        #expect(stage.band.playing?.clip == 1 && stage.band.playing?.of == 3)
        #expect(!stage.model.showsPlayer && stage.model.isSayingOnCard, "it plays on the card, as a said text")

        stage.source.last.finish()
        #expect(stage.source.last.url.lastPathComponent == stage.voice.url(text: lines[0]).lastPathComponent)
        #expect(stage.band.playing?.clip == 2)
        stage.source.last.finish()
        #expect(stage.source.last.url.lastPathComponent == stage.voice.url(text: lines[1]).lastPathComponent, "the text's second line")
        #expect(stage.band.playing?.clip == 2)
        stage.source.last.finish()
        #expect(stage.source.last.url.lastPathComponent == video.file && stage.band.playing?.clip == 3)
        stage.source.last.finish()
        #expect(reader.isAtEnd && stage.band.playing == nil, "once: it stops at the end")

        // The text is a said text like any other: under Senaste, and never made twice.
        let said = try #require(stage.model.saidDrill(for: lines.joined(separator: "\n")))
        #expect(said.said == true && stage.drills.drills.count == 1)
        #expect(stage.model.saidText(lines.joined(separator: "\n"))?.id == said.id)
        #expect(stage.drills.drill(stage.store.bandID) == nil, "the band itself is never saved as a text")
    }

    /// D335 (Kelly Ke111 §11): a recording has no sentences: 2 presses = the next clip, 3 = its own beginning.
    @Test func twoPressesGoToTheNextClipThreeToARecordingsBeginningAndTheLockScreenSaysTheClip() async throws {
        let stage = try A174.Stage()
        try stage.voiced(["Ett."])
        await stage.band.startRecording()
        stage.band.stopRecording()
        stage.band.addText("Ett.")
        await stage.band.startRecording()
        stage.band.stopRecording()
        #expect(await stage.band.play(repeatMinutes: nil) == .playing)
        let reader = try #require(stage.session.reader)
        var shown = RepetitionSession.sayingNowPlaying(reader, notes: "Ditt band", clips: true)
        #expect(shown.title == "Inspelning 0:42" && shown.artist == "EarMind · Klipp 1 av 3" && shown.album == "Ditt band")
        stage.session.press(.short) // 2 presses
        #expect(stage.band.playing?.clip == 2)
        #expect(stage.source.last.url.lastPathComponent == stage.voice.url(text: "Ett.").lastPathComponent)
        shown = RepetitionSession.sayingNowPlaying(reader, notes: "Ditt band", clips: true)
        #expect(shown.title == "Ett." && shown.artist == "EarMind · Klipp 2 av 3")
        stage.session.press(.short)
        #expect(stage.band.playing?.clip == 3)
        let third = stage.source.last
        third.currentTime = 5
        stage.session.press(.pauseToggle) // 3 presses in a recording: its own beginning
        #expect(stage.band.playing?.clip == 3 && stage.source.last === third && third.currentTime == 0 && third.isPlaying)
        #expect(stage.session.saying?.band?.starts == [0, 1, 2] && stage.session.saying?.band?.files == [0, 2])
    }

    /// D335 (Kelly Ke111 §11): in a text clip the presses step by sentence, and go on over the clips' borders.
    @Test func inTextClipsThePressesStepBySentenceOverTheClipsBorders() async throws {
        let stage = try A174.Stage()
        try stage.voiced(["Ett.", "Två.", "Tre."])
        stage.band.addText("Ett.\nTvå.")
        stage.band.addText("Tre.")
        #expect(await stage.band.play(repeatMinutes: nil) == .playing)
        let reader = try #require(stage.session.reader)
        #expect(reader.wholeParts.isEmpty && stage.band.playing?.clip == 1)
        stage.session.press(.short) // 2 presses: the next sentence, in the same clip
        #expect(stage.band.playing?.clip == 1 && stage.source.last.url.lastPathComponent == stage.voice.url(text: "Två.").lastPathComponent)
        stage.session.press(.short) // over the border: the next clip's first sentence
        #expect(stage.band.playing?.clip == 2 && stage.source.last.url.lastPathComponent == stage.voice.url(text: "Tre.").lastPathComponent)
        stage.session.press(.pauseToggle) // 3 presses: the clip before's last sentence
        #expect(stage.band.playing?.clip == 1 && stage.source.last.url.lastPathComponent == stage.voice.url(text: "Två.").lastPathComponent)
        stage.model.end()
    }

    @Test func iEnKvartPlaysTheWholeBandAgainUntilTheTimeIsOut() async throws {
        let stage = try A174.Stage()
        await stage.band.startRecording()
        let first = try #require(stage.band.stopRecording())
        await stage.band.startRecording()
        let second = try #require(stage.band.stopRecording())
        #expect(await stage.band.play(repeatMinutes: 15) == .playing)
        #expect(stage.session.saying?.repeatMinutes == 15)
        stage.source.last.finish()
        #expect(stage.source.last.url.lastPathComponent == second.file)
        stage.clock.date += 60
        stage.source.last.finish()
        #expect(stage.source.last.url.lastPathComponent == first.file && stage.session.readingLap == 2, "round two, from the first clip")
        stage.source.last.finish()
        stage.clock.date += 15 * 60
        stage.source.last.finish()
        #expect(stage.session.reader?.isAtEnd == true && stage.session.readingLap == 2, "the time is out: the round is played to its end, then it stops")
    }

    @Test func aTextWithoutSoundIsRefusedAndNothingPlays() async throws {
        let stage = try A174.Stage()
        await stage.band.startRecording()
        stage.band.stopRecording()
        stage.band.addText("Ett.")
        let said = try #require(stage.model.saidText("Ett."))
        stage.voice.stagedProblems[said.id] = CloudDrillAudio.unavailableLine
        #expect(await stage.band.play(repeatMinutes: nil) == .refused(CloudDrillAudio.unavailableLine))
        #expect(stage.session.reader == nil && stage.band.problem == CloudDrillAudio.unavailableLine)
    }

    @Test func aBandOfOnlyFilesNeedsNoServerAndNoCredits() async throws {
        let stage = try A174.Stage()
        await stage.band.startRecording()
        stage.band.stopRecording()
        #expect(await stage.band.play(repeatMinutes: nil) == .playing)
        #expect(stage.drills.drills.isEmpty, "nothing saved as a text, nothing asked of the server")
        stage.model.end()
        #expect(stage.band.playing == nil)
    }

    @Test func omEnTimmeGoesOverIntoTheBandWithTheScreenLocked() async throws {
        let stage = try A174.Stage()
        try stage.voiced(["Ett."])
        await stage.band.startRecording()
        let recording = try #require(stage.band.stopRecording())
        stage.band.addText("Ett.")
        #expect(await stage.band.playLater(after: 120, repeatMinutes: 15))
        #expect(stage.session.isWaiting && stage.source.made.isEmpty, "silence, and nothing of the band yet")
        #expect(stage.drills.drills.count == 1, "the text was saved and its sound asked for when Spela was pressed")
        let silent = stage.timers.last
        #expect(silent.pending != nil)

        stage.clock.date += 120
        silent.fire()
        for _ in 0..<200 where stage.session.reader == nil { await Task.yield() }
        let reader = try #require(stage.session.reader)
        #expect(!stage.session.isWaiting && !stage.session.isHolding && stage.session.isActive)
        #expect(stage.source.last.url.lastPathComponent == recording.file && reader.sections.count == 2)
        #expect(stage.session.saying?.repeatMinutes == 15 && stage.band.later == nil)
        #expect(stage.reminders.cancels == 1, "it began, so the reminder is not needed")
    }

    @Test func aRecordingAndAVideosSoundNeverGoToAVoiceOrTheServer() async throws {
        let audio = A174.CountingAudio()
        let stage = try A174.Stage(audio: audio)
        let before = audio.asked // whatever the model asks of it at its own start
        await stage.band.startRecording()
        let recording = try #require(stage.band.stopRecording())
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("picked-\(UUID().uuidString).mov")
        try Data("video".utf8).write(to: copy)
        let video = try #require(await stage.band.addVideo(from: copy))

        #expect(await stage.band.play(repeatMinutes: 15) == .playing)
        stage.source.last.finish()
        stage.source.last.finish() // round two begins
        #expect(stage.source.made.map(\.url.lastPathComponent) == [recording.file, video.file, recording.file].compactMap { $0 })
        #expect(audio.asked == before, "nothing was asked of the voice or the server: no /tts, no /drill, no credits")
        #expect(stage.drills.drills.isEmpty, "and nothing was saved as a text")

        stage.model.end()
        #expect(await stage.band.playLater(after: 120, repeatMinutes: nil))
        stage.clock.date += 120
        stage.timers.last.fire()
        for _ in 0..<200 where stage.session.reader == nil { await Task.yield() }
        #expect(stage.session.reader != nil && audio.asked == before, "nor when it is played later")
        // The files are played as they are: the very files that were recorded and taken out.
        let plan = SayBandPlan.make(id: stage.store.bandID, clips: stage.band.clips, texts: [:]) { stage.store.url($0) }
        #expect(plan.pieces.allSatisfy { $0.drillID == nil && $0.file != nil })
    }

    #if DEBUG
    /// Toby (T64): the slow server on demand is only what the launch argument says, and never longer than two minutes.
    @Test func theSlowServerOnDemandIsOffWithoutItsArgument() throws {
        let defaults = try #require(UserDefaults(suiteName: "a174-\(UUID().uuidString)"))
        #expect(SayServerDelay.seconds(defaults) == 0)
        defaults.set(22, forKey: SayServerDelay.argument)
        #expect(SayServerDelay.seconds(defaults) == 22)
        defaults.set(900, forKey: SayServerDelay.argument)
        #expect(SayServerDelay.seconds(defaults) == 120)
        defaults.set(-5, forKey: SayServerDelay.argument)
        #expect(SayServerDelay.seconds(defaults) == 0)
    }

    @Test func thePretendVideoWritesThreeSecondsOfSilence() async throws {
        let folder = try A79A81RepetitionTests.folder("a174")
        let sound = folder.appendingPathComponent("s.wav")
        let made = try await PretendVideoSound().extract(from: folder.appendingPathComponent("x.mov"), to: sound) { _ in }
        #expect(made.seconds == 3 && FileManager.default.fileExists(atPath: sound.path))
    }
    #endif
}
