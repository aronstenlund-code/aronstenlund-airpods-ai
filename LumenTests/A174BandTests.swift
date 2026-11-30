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
        func pass(_ seconds: TimeInterval) { date += seconds }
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
        var ended = 0
        var answer: SayBandStart = .playing
        var place: (clip: Int, of: Int)?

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
            band.wait = { _ in try? await Task.sleep(for: .seconds(3_600)) } // never by itself in a test
            self.folder = folder
            self.store = store
            self.recorder = recorder
            self.reminders = reminders
            self.source = source
            self.clock = clock
            self.band = band
            band.player = { [unowned self] clips, minutes in
                self.played.append((clips, minutes))
                return self.answer
            }
            band.playingPlace = { [unowned self] in self.place }
            band.endPlayback = { [unowned self] in self.ended += 1 }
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

        init() throws {
            let folder = try A79A81RepetitionTests.folder("a174")
            let drills = DrillStore(url: folder.appendingPathComponent("drills.json"))
            let defaults = UserDefaults(suiteName: "a174-\(UUID().uuidString)") ?? .standard
            let source = MockSource()
            let clock = Clock()
            let session = RepetitionSession(inputs: [], makeSource: { source }, makeTimer: { MockTimer() }, defaults: defaults,
                                            activatesAudioSession: false)
            session.now = { clock.date }
            let voice = DeviceVoiceDrillAudio(folder: folder, makesSound: false)
            let model = RepetitionModel(store: drills, session: session, maker: MockDrillMaker(), audio: voice,
                                        sharing: DrillShareClient(cloud: nil), remote: RemoteCommandHub(), cloud: nil,
                                        defaults: defaults)
            let store = SayBandStore(folder: folder.appendingPathComponent("band"))
            let band = SayBandModel(store: store, recorder: Recorder(), video: Video(), reminders: Reminders(),
                                    makeSource: { source }, activatePlayback: {})
            band.player = { [unowned model, unowned store] clips, minutes in
                await model.playBand(clips, id: store.bandID, repeatMinutes: minutes) { store.url($0) }
            }
            band.playingPlace = { [unowned model] in model.playingBandClip }
            model.band = band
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
        #expect(SayBandText.laterLine == "Om en timme får du en påminnelse. Tryck på den, så börjar det.")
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
        #expect(plan.titles == ["Inspelning 0:42", "Fotosyntes Växter gör socker av ljus.", "Video 2:14"])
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
        #expect(rig.band.problem == "Videon har inget ljud." && rig.band.clips.isEmpty && rig.band.videoProgress == nil)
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

/// D281: "Om en timme" is a reminder to tap; with the app open at that time the band begins by itself.
@MainActor
@Suite struct A174LaterTests {
    @Test func omEnTimmeSetsAReminder() async throws {
        let rig = try A174.Rig()
        #expect(await rig.band.playLater(repeatMinutes: 15) == false, "nothing to play")
        rig.band.addText("Ett")
        #expect(await rig.band.playLater(repeatMinutes: 15))
        let at = rig.clock.date.addingTimeInterval(3_600)
        #expect(rig.reminders.scheduled == [at])
        #expect(rig.reminders.titles == ["Dags att lyssna · Tryck här, så börjar det i dina AirPods."])
        #expect(rig.band.later == SayLater(at: at, repeatMinutes: 15) && rig.played.isEmpty, "nothing plays now")

        // There after the app was closed.
        #expect(SayBandStore(folder: rig.folder).later == SayLater(at: at, repeatMinutes: 15))
        rig.band.cancelLater()
        #expect(rig.band.later == nil && rig.reminders.cancels == 1 && SayBandStore(folder: rig.folder).later == nil)
    }

    @Test func withoutNotificationsItSaysSo() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        rig.reminders.allowed = false
        #expect(await rig.band.playLater(repeatMinutes: nil) == false)
        #expect(rig.band.later == nil)
        #expect(rig.band.problem == "EarMind får inte skicka påminnelser. Slå på dem i Inställningar › EarMind › Aviseringar.")
    }

    @Test func aTapOnTheReminderPlaysTheBand() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        await rig.band.playLater(repeatMinutes: 60)
        rig.clock.date += 3_600 + 40 * 60 // tapped 40 minutes late: a tap always plays
        #expect(await rig.band.reminderCame(tapped: true) == .playing)
        #expect(rig.played.count == 1 && rig.played[0].minutes == 60)
        #expect(rig.band.later == nil && rig.store.later == nil)
        #expect(await rig.band.reminderCame(tapped: false) == .empty && rig.played.count == 1, "only once")
    }

    @Test func withTheAppOpenItBeginsByItself() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        await rig.band.playLater(repeatMinutes: nil)
        #expect(await rig.band.reminderCame(tapped: false) == .empty && rig.played.isEmpty, "not before its time")
        await rig.band.cameBack()
        #expect(rig.played.isEmpty)
        rig.clock.date += 3_600 + 5
        await rig.band.cameBack()
        #expect(rig.played.count == 1 && rig.band.later == nil, "the app was open (or opened) as the time came")
    }

    @Test func theWaitInTheAppPlaysWhenTheTimeComes() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        let clock = rig.clock
        rig.band.wait = { seconds in await clock.pass(seconds) }
        await rig.band.playLater(after: 600, repeatMinutes: 15)
        for _ in 0..<200 where rig.played.isEmpty { await Task.yield() }
        try await Task.sleep(for: .milliseconds(50))
        #expect(rig.played.count == 1 && rig.played[0].minutes == 15 && rig.band.later == nil)
    }

    @Test func longAfterTheTimeNothingBeginsByItself() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        await rig.band.playLater(repeatMinutes: 15)
        rig.clock.date += 3_600 + 16 * 60
        #expect(rig.band.later == nil, "not shown as waited for any more")
        await rig.band.cameBack()
        #expect(rig.played.isEmpty && rig.store.later == nil)
        // The reminder is still in the list: a tap on it plays, as long as nothing else of the band plays.
        rig.place = (1, 1)
        #expect(await rig.band.reminderCame(tapped: true) == .empty)
        rig.place = nil
        #expect(await rig.band.reminderCame(tapped: true) == .playing && rig.played.last?.minutes == 15)
    }

    @Test func spelaNowForgetsATimeThatHasPassed() async throws {
        let rig = try A174.Rig()
        rig.band.addText("Ett")
        await rig.band.playLater(repeatMinutes: nil)
        await rig.band.play(repeatMinutes: nil)
        #expect(rig.store.later != nil, "Spela now leaves a coming time alone")
        rig.clock.date += 3_700
        await rig.band.play(repeatMinutes: nil)
        #expect(rig.store.later == nil)
        rig.band.addText("Två")
        await rig.band.playLater(repeatMinutes: nil)
        rig.band.clear()
        #expect(rig.store.later == nil && rig.reminders.cancels >= 1, "no reminder for an empty band")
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
        #expect(reader.sections.count == 3 && reader.stepsBySection)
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

    @Test func twoAndThreePressesStepByClipAndTheLockScreenSaysTheClip() async throws {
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
        stage.session.press(.pauseToggle) // 3 presses, early in the clip: the one before
        #expect(stage.band.playing?.clip == 2)
        #expect(stage.session.saying?.band?.starts == [0, 1, 2])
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

    #if DEBUG
    @Test func thePretendVideoWritesThreeSecondsOfSilence() async throws {
        let folder = try A79A81RepetitionTests.folder("a174")
        let sound = folder.appendingPathComponent("s.wav")
        let made = try await PretendVideoSound().extract(from: folder.appendingPathComponent("x.mov"), to: sound) { _ in }
        #expect(made.seconds == 3 && FileManager.default.fileExists(atPath: sound.path))
    }
    #endif
}
