import Foundation
import Observation

/// A174 (D280, Kelly Ke99): the band in "Säg i AirPods". What the user wants to hear, one clip after the other: a
/// text read by a voice, an own recording, the sound of a video. It plays in order through the same player as a said
/// text (so the AirPods presses, the Lock Screen and the interruptions are A172's), "I en kvart" and "I en timme"
/// play the whole band again until the time is out, and "Om en timme" waits with silence playing and begins by
/// itself, also with the screen locked (D281).
///
/// Recordings and video sound are made and kept on the phone and are played exactly as they are: no voice reads
/// them, nothing of them goes to the server, and they cost nothing (D281). Only a text's words go to the server, as
/// for any said text. The views are Angela Fable's (A173).
@MainActor
@Observable
final class SayBandModel {
    let store: SayBandStore
    @ObservationIgnored private let recorder: any OwnRecording
    @ObservationIgnored private let video: any VideoSoundExtracting
    @ObservationIgnored private let reminders: any SayReminding
    @ObservationIgnored private let makeSource: @MainActor () -> any RepetitionAudioSource
    @ObservationIgnored private let activatePlayback: @MainActor () -> Void

    /// Plays these clips: once, for some minutes, or until Stoppa (the app sets it: `RepetitionModel.playBand`).
    @ObservationIgnored var player: (@MainActor ([SayClip], SayHowLong) async -> SayBandStart)?
    /// The clip that plays now and how many there are (the app sets it, from the player).
    @ObservationIgnored var playingPlace: (@MainActor () -> (clip: Int, of: Int)?)?
    /// One thing at a time: called before a recording or a listen starts, to end what plays.
    @ObservationIgnored var endPlayback: (@MainActor () -> Void)?
    /// What a text would cost to play (the app sets it: `RepetitionModel.sayCost`).
    @ObservationIgnored var costOf: (@MainActor (String, SaySound) async -> Int?)?
    /// D281: makes ready what the band needs to play later: a text's sound is asked for now (the app sets it:
    /// `RepetitionModel.prepareBand`).
    @ObservationIgnored var prepare: (@MainActor ([SayClip]) async -> SayBandStart)?
    /// D281: the wait in the player's own audio session, with silence playing and the countdown on the Lock Screen
    /// (the app sets these: `RepetitionSession.waitToBegin`, `cancelWait`, `resumeWait`, `isWaiting`). The closure is
    /// called with true when the time has come, false when the wait was given up long after it.
    @ObservationIgnored var startWait: (@MainActor (Date, String, Bool, @escaping @MainActor (Bool) -> Void) -> Void)?
    @ObservationIgnored var cancelWait: (@MainActor () -> Void)?
    @ObservationIgnored var resumeWait: (@MainActor () -> Void)?
    @ObservationIgnored var isWaiting: (@MainActor () -> Bool)?
    /// Something else plays in the player now.
    @ObservationIgnored var isBusy: (@MainActor () -> Bool)?
    /// The app's test mode is on (the hidden "om 2 minuter").
    @ObservationIgnored var testMode: @MainActor () -> Bool = { false }
    @ObservationIgnored var now: @MainActor () -> Date = { Date() }

    /// Why the last thing asked for did not happen (the microphone, a video without sound, no reminders). Nil when
    /// it went well.
    private(set) var problem: String?
    private(set) var isRecording = false
    /// 0…1 while a video's sound is taken out; nil otherwise.
    private(set) var videoProgress: Double?
    /// The clip being listened to on its own ("Lyssna").
    private(set) var previewing: UUID?

    @ObservationIgnored private var pendingURL: URL?
    @ObservationIgnored private var previewPlayer: (any RepetitionAudioPlayer)?
    /// "Om en timme" that was not played in time keeps how long it was to play, for a late tap on its reminder.
    @ObservationIgnored private var missed: SayHowLong?

    /// D283: the app was opened this long after the time, at most, for the band to begin by itself.
    nonisolated static let lateLimit: TimeInterval = RepetitionSession.waitLateLimit

    init(store: SayBandStore, recorder: (any OwnRecording)? = nil, video: any VideoSoundExtracting = AVVideoSoundExtractor(),
         reminders: any SayReminding = NotificationSayReminder(),
         makeSource: @escaping @MainActor () -> any RepetitionAudioSource = { FileRepetitionAudioSource() },
         activatePlayback: @escaping @MainActor () -> Void = { OwnDeckModel.activatePlaybackSession() }) {
        self.store = store
        self.recorder = recorder ?? OwnRecorder()
        self.video = video
        self.reminders = reminders
        self.makeSource = makeSource
        self.activatePlayback = activatePlayback
        self.recorder.onLimit = { [weak self] in self?.stopRecording() }
    }

    // MARK: The band

    var clips: [SayClip] { store.clips }
    /// About how long one round takes.
    var seconds: Double { clips.reduce(0) { $0 + $1.seconds } }
    var playing: (clip: Int, of: Int)? { playingPlace?() }

    func posterURL(_ clip: SayClip) -> URL? { clip.poster.map { store.url($0) } }

    /// A text to be read by a voice. Nil when there are no words in it.
    @discardableResult
    func addText(_ text: String, sound: SaySound = .plain) -> SayClip? {
        let words = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !SaidText.parts(words).isEmpty else { return nil }
        let clip = SayClip.text(words, sound: sound)
        store.set(store.clips + [clip])
        return clip
    }

    /// −1 moves the clip up, +1 down.
    func move(_ id: UUID, by delta: Int) {
        var clips = store.clips
        guard let from = clips.firstIndex(where: { $0.id == id }), clips.indices.contains(from + delta), delta != 0 else { return }
        clips.swapAt(from, from + delta)
        store.set(clips)
    }

    /// The clip and its sound; a text's said text stays under Senaste.
    func remove(_ id: UUID) {
        guard let clip = store.clips.first(where: { $0.id == id }) else { return }
        if previewing == id { stopPreview() }
        store.removeFiles(of: clip)
        store.set(store.clips.filter { $0.id != id })
        if store.clips.isEmpty { cancelLater() }
    }

    func clear() {
        stopPreview()
        cancelRecording()
        for clip in store.clips { store.removeFiles(of: clip) }
        store.set([])
        cancelLater()
    }

    /// What the band's texts would cost to play now. Nil when it is free or the server cannot be asked.
    func cost() async -> Int? {
        guard let costOf else { return nil }
        var sum = 0
        for clip in store.clips where clip.kind == .text {
            guard let text = clip.text, let cost = await costOf(text, clip.sound) else { continue }
            sum += cost
        }
        return sum > 0 ? sum : nil
    }

    // MARK: Spela in (Ke99 §2b)

    var recordingElapsed: TimeInterval { recorder.elapsed }
    var recordingLevel: Double? { recorder.levelDBFS }

    /// Starts recording. The first time, iOS asks for the microphone. Stopping keeps it as a clip.
    func startRecording() async {
        stopPreview()
        if isRecording { stopRecording() }
        endPlayback?()
        problem = nil
        let url = store.newFileURL(fileExtension: recorder.fileExtension)
        do throws(OwnRecordingError) {
            try await recorder.start(to: url)
        } catch {
            problem = OwnDeckModel.words(for: error)
            return
        }
        pendingURL = url
        isRecording = true
    }

    /// Stops and keeps the recording as the band's last clip. Nil when nothing was recorded.
    @discardableResult
    func stopRecording() -> SayClip? {
        guard isRecording, let url = pendingURL else { return nil }
        isRecording = false
        pendingURL = nil
        defer { retakeWait() }
        guard let seconds = recorder.stop(), seconds >= OwnDeckModel.shortestRecording,
              FileManager.default.fileExists(atPath: url.path) else {
            try? FileManager.default.removeItem(at: url)
            return nil
        }
        let clip = SayClip(kind: .recording, file: url.lastPathComponent, seconds: seconds)
        store.set(store.clips + [clip])
        return clip
    }

    /// Stops and throws the recording away.
    func cancelRecording() {
        guard isRecording else { return }
        isRecording = false
        recorder.cancel()
        if let pendingURL { try? FileManager.default.removeItem(at: pendingURL) }
        pendingURL = nil
        retakeWait()
    }

    // MARK: Bifoga en video (Ke99 §2c)

    /// Takes the sound out of the video, on the phone, and keeps it as the band's last clip. The video itself is not
    /// kept: a copy in the app's temporary folder (`PickedVideo`) is removed here. Nil when it has no sound or could
    /// not be read; `problem` says which.
    @discardableResult
    func addVideo(from url: URL) async -> SayClip? {
        guard videoProgress == nil else { return nil }
        problem = nil
        videoProgress = 0
        let scoped = url.startAccessingSecurityScopedResource()
        let sound = store.newFileURL(fileExtension: video.fileExtension)
        var clip: SayClip?
        do {
            let made = try await video.extract(from: url, to: sound) { [weak self] value in
                Task { @MainActor in self?.noteVideoProgress(value) }
            }
            var new = SayClip(kind: .video, file: sound.lastPathComponent, seconds: made.seconds)
            if let poster = made.poster {
                let name = "\(new.id.uuidString).jpg"
                if (try? poster.write(to: store.url(name), options: .atomic)) != nil { new.poster = name }
            }
            store.set(store.clips + [new])
            clip = new
        } catch {
            try? FileManager.default.removeItem(at: sound)
            problem = (error as? VideoSoundError) == .noSound ? SayBandText.noSoundInVideo : SayBandText.videoFailed
        }
        videoProgress = nil
        if scoped { url.stopAccessingSecurityScopedResource() }
        // Only the app's own copy is removed, never a file the user chose in Filer.
        if url.standardizedFileURL.path.hasPrefix(FileManager.default.temporaryDirectory.standardizedFileURL.path) {
            try? FileManager.default.removeItem(at: url)
        }
        return clip
    }

    private func noteVideoProgress(_ value: Double) {
        guard let soFar = videoProgress else { return }
        videoProgress = max(soFar, min(max(value, 0), 1))
    }

    // MARK: Lyssna på ett klipp

    /// Plays a recording or a video's sound once. A text is not played here (its sound is made at Spela).
    func preview(_ id: UUID) async {
        stopPreview()
        if isRecording { stopRecording() }
        guard let clip = store.clips.first(where: { $0.id == id }), let name = clip.file,
              let player = try? makeSource().player(for: store.url(name)) else { return }
        endPlayback?()
        activatePlayback()
        previewing = id
        player.onFinish = { [weak self] in
            guard let self, self.previewing == id else { return }
            self.previewPlayer = nil
            self.previewing = nil
            self.retakeWait()
        }
        previewPlayer = player
        player.play(until: nil)
    }

    func stopPreview() {
        let wasListening = previewing != nil
        previewPlayer?.stop()
        previewPlayer = nil
        previewing = nil
        if wasListening { retakeWait() }
    }

    /// A recording or a listen took the sound from a wait ("Om en timme"): the wait is taken up again after it.
    private func retakeWait() {
        guard store.later != nil else { return }
        Task { await cameBack() }
    }

    // MARK: Spela (Ke99 §4–§6)

    /// Plays the band in order, now. `repeatMinutes`: nil once, else the whole band again until the time is out.
    /// A time that was waited for is let go: one thing at a time.
    @discardableResult
    func play(repeatMinutes: Int?) async -> SayBandStart {
        await play(SayHowLong(repeatMinutes: repeatMinutes))
    }

    /// A176 (D287): once, for any number of minutes, or the whole band again and again until Stoppa.
    @discardableResult
    func play(_ howLong: SayHowLong) async -> SayBandStart {
        if store.later != nil { cancelLater() }
        return await begin(howLong)
    }

    @discardableResult
    private func begin(_ howLong: SayHowLong) async -> SayBandStart {
        stopPreview()
        if isRecording { stopRecording() }
        problem = nil
        guard !store.clips.isEmpty, let player else { return .empty }
        let result = await player(store.clips, howLong)
        if case .refused(let line) = result { problem = line }
        return result
    }

    // MARK: Om en timme (D281, D283)

    /// What is waited for; nil when nothing is, or when its time passed long ago.
    var later: SayLater? {
        store.later.flatMap { now().timeIntervalSince($0.at) <= Self.lateLimit ? $0 : nil }
    }

    /// The hidden choice for trying "Om en timme" on a phone without waiting an hour: "om 2 minuter". Nil outside
    /// the test mode.
    var testDelay: TimeInterval? { testMode() ? Self.shortDelay : nil }
    nonisolated static let shortDelay: TimeInterval = 120

    /// D298: all of this only for a start at most an hour away; further away, see `playLater(at:_:clock:)`.
    /// "Spela om en timme" (D281). It starts now: a text's sound is asked for at once, then the app waits in the
    /// player's own audio session with silence playing, the Lock Screen counts down, and at the time the band
    /// begins, also with the screen locked. A reminder a little after the time is the way back if iOS has put the
    /// app to rest all the same (a long call, another app that plays); it is not needed for the band to begin.
    /// False when the band is empty or a text could not get its sound (`problem` says why).
    @discardableResult
    func playLater(after seconds: TimeInterval = 3_600, repeatMinutes: Int?) async -> Bool {
        await playLater(at: now().addingTimeInterval(seconds), SayHowLong(repeatMinutes: repeatMinutes))
    }

    /// D298: this start would come by its reminder (more than an hour away), not by the silent wait. For the view,
    /// before Spela; `SayBandText.laterLine` says it in words.
    func startsByReminder(_ when: SayWhen) -> Bool {
        guard let date = when.date(from: now()) else { return false }
        return SayLater.startsByReminder(at: date, now: now())
    }

    /// A176 (D287): at any time (now + an hour, or a clock time today or tomorrow) and for any length. `.now` plays
    /// at once.
    @discardableResult
    func playLater(_ when: SayWhen, _ howLong: SayHowLong) async -> Bool {
        guard let date = when.date(from: now()) else { return await play(howLong) == .playing }
        // Ke103: a chosen clock time is said as the clock time while it waits; "Om en timme" counts the minutes.
        return await playLater(at: date, howLong, clock: when != .inAnHour)
    }

    @discardableResult
    func playLater(at date: Date, _ howLong: SayHowLong, clock: Bool = false) async -> Bool {
        stopPreview()
        if isRecording { stopRecording() }
        problem = nil
        guard !store.clips.isEmpty else { return false }
        if let prepare, case .refused(let line) = await prepare(store.clips) {
            problem = line
            return false
        }
        let at = max(date, now())
        if SayLater.startsByReminder(at: at, now: now()) {
            // D298: more than an hour away. The reminder is set at the time itself and is the way in: a tap on it
            // plays the band. Nothing waits in the player, so no silence plays in the background. Without
            // notifications such a start would never come, so it is said and nothing is set.
            guard await reminders.schedule(at: at, title: SayBandText.reminderTitle, body: SayBandText.reminderBody) else {
                problem = SayBandText.needsReminders
                return false
            }
            if isWaiting?() == true { cancelWait?() } // a wait for an earlier time: one plan at a time
            missed = nil
            store.set(later: SayLater(at: at, howLong: howLong, clock: clock, byReminder: true))
            return true
        }
        missed = nil
        store.set(later: SayLater(at: at, howLong: howLong, clock: clock))
        beginWait()
        // Not allowed is not a problem: the band begins without it.
        _ = await reminders.schedule(at: at.addingTimeInterval(Self.reminderDelay), title: SayBandText.reminderTitle,
                                     body: SayBandText.reminderBody)
        return true
    }

    /// The reminder comes this long after the time, so it is only seen when the band did not begin by itself.
    nonisolated static let reminderDelay: TimeInterval = 30

    /// "Avbryt": nothing will begin.
    func cancelLater() {
        guard store.later != nil else { return }
        cancelWait?()
        reminders.cancel()
        store.set(later: nil)
    }

    /// D298: never for a start that comes by its reminder, and never while more than an hour is left (a plan
    /// saved before D298 has no mark; it waits with silence only in its last hour).
    private func beginWait() {
        guard let later = store.later, !later.startsByReminder, !SayLater.startsByReminder(at: later.at, now: now()),
              let startWait else { return }
        startWait(later.at, SayBandText.bandName, later.showsClock) { [weak self] begins in
            Task { await self?.waitEnded(begins: begins) }
        }
    }

    /// The player's wait is over: the time has come (`begins`), or it was given up long after the time.
    private func waitEnded(begins: Bool) async {
        guard let later = store.later else { return }
        store.set(later: nil)
        if begins {
            reminders.cancel()
            await begin(later.howLong)
        } else {
            // The reminder has come by now; a tap on it still plays.
            missed = later.howLong
        }
    }

    /// The reminder came. `tapped`: the user tapped it (then the band plays however late it is); otherwise its time
    /// came with the app open.
    @discardableResult
    func reminderCame(tapped: Bool) async -> SayBandStart {
        guard let later = store.later else {
            // A late tap on a reminder whose time the app has already let go; never over something that plays.
            guard tapped, playing == nil, !store.clips.isEmpty else { return .empty }
            reminders.cancel()
            return await begin(missed ?? .once)
        }
        if !tapped {
            // With the app open the wait itself begins the band; the reminder only nudges it.
            await cameBack()
            return .empty
        }
        guard later.at <= now() else { return .empty } // an old reminder, while a new time is waited for
        cancelWait?()
        reminders.cancel()
        store.set(later: nil)
        return await begin(later.howLong)
    }

    /// The app became active. A wait that iOS held goes on. A wait that is gone (the app was closed, or something
    /// else took the sound) is taken up again. A time that has just come begins; one that is long past is let go.
    func cameBack() async {
        guard let later = store.later else { return }
        if isWaiting?() == true {
            resumeWait?()
            return
        }
        if later.at > now() {
            if isBusy?() != true, !isRecording, previewing == nil { beginWait() }
            return
        }
        store.set(later: nil)
        if isDue(later) {
            reminders.cancel()
            await begin(later.howLong)
        } else {
            missed = later.howLong
        }
    }

    private func isDue(_ later: SayLater) -> Bool {
        let late = now().timeIntervalSince(later.at)
        return late >= 0 && late <= Self.lateLimit
    }
}
