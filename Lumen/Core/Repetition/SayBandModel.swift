import Foundation
import Observation

/// A174 (D280, Kelly Ke99): the band in "Säg i AirPods". What the user wants to hear, one clip after the other: a
/// text read by a voice, an own recording, the sound of a video. It plays in order through the same player as a said
/// text (so the AirPods presses, the Lock Screen and the interruptions are A172's), "I en kvart" and "I en timme"
/// play the whole band again until the time is out, and "Om en timme" sets a reminder to tap (D281).
///
/// Recordings and video sound are made and kept on the phone. Only a text's words go to the server, as for any said
/// text. The views are Angela Fable's (A173).
@MainActor
@Observable
final class SayBandModel {
    let store: SayBandStore
    @ObservationIgnored private let recorder: any OwnRecording
    @ObservationIgnored private let video: any VideoSoundExtracting
    @ObservationIgnored private let reminders: any SayReminding
    @ObservationIgnored private let makeSource: @MainActor () -> any RepetitionAudioSource
    @ObservationIgnored private let activatePlayback: @MainActor () -> Void

    /// Plays these clips (the app sets it: `RepetitionModel.playBand`).
    @ObservationIgnored var player: (@MainActor ([SayClip], Int?) async -> SayBandStart)?
    /// The clip that plays now and how many there are (the app sets it, from the player).
    @ObservationIgnored var playingPlace: (@MainActor () -> (clip: Int, of: Int)?)?
    /// One thing at a time: called before a recording or a listen starts, to end what plays.
    @ObservationIgnored var endPlayback: (@MainActor () -> Void)?
    /// What a text would cost to play (the app sets it: `RepetitionModel.sayCost`).
    @ObservationIgnored var costOf: (@MainActor (String, SaySound) async -> Int?)?
    @ObservationIgnored var now: @MainActor () -> Date = { Date() }
    /// Waits this many seconds (the tests put their own in its place).
    @ObservationIgnored var wait: @Sendable (TimeInterval) async -> Void = { try? await Task.sleep(for: .seconds($0)) }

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
    @ObservationIgnored private var laterTask: Task<Void, Never>?
    /// "Om en timme" that was not played in time keeps how long it was to play, for a late tap on its reminder.
    @ObservationIgnored private var missedRepeat: Int?

    /// D281: the app was opened (or woke) this long after the time, at most, for the band to begin by itself.
    nonisolated static let lateLimit: TimeInterval = 15 * 60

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
        if store.later != nil { watchLater() }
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
        }
        previewPlayer = player
        player.play(until: nil)
    }

    func stopPreview() {
        previewPlayer?.stop()
        previewPlayer = nil
        previewing = nil
    }

    // MARK: Spela (Ke99 §4–§6)

    /// Plays the band in order. `repeatMinutes`: nil once, else the whole band again until the time is out.
    @discardableResult
    func play(repeatMinutes: Int?) async -> SayBandStart {
        stopPreview()
        if isRecording { stopRecording() }
        problem = nil
        // A time that has passed is not waited for any more.
        if let later = store.later, later.at <= now() { forgetLater() }
        guard !store.clips.isEmpty, let player else { return .empty }
        let result = await player(store.clips, repeatMinutes)
        if case .refused(let line) = result { problem = line }
        return result
    }

    // MARK: Om en timme (D281)

    /// What is waited for; nil when nothing is, or when its time passed long ago.
    var later: SayLater? {
        store.later.flatMap { now().timeIntervalSince($0.at) <= Self.lateLimit ? $0 : nil }
    }

    /// Sets a reminder for the band. iOS does not let an app begin to play by itself with the screen locked, so the
    /// band begins when the reminder is tapped; with the app open at that time it begins by itself. False when
    /// notifications are not allowed (`problem` says so) or the band is empty.
    @discardableResult
    func playLater(after seconds: TimeInterval = 3_600, repeatMinutes: Int?) async -> Bool {
        problem = nil
        guard !store.clips.isEmpty else { return false }
        let at = now().addingTimeInterval(seconds)
        guard await reminders.schedule(at: at, title: SayBandText.reminderTitle, body: SayBandText.reminderBody) else {
            problem = SayBandText.remindersOff
            return false
        }
        missedRepeat = nil
        store.set(later: SayLater(at: at, repeatMinutes: repeatMinutes))
        watchLater()
        return true
    }

    func cancelLater() {
        guard store.later != nil || laterTask != nil else { return }
        reminders.cancel()
        forgetLater()
    }

    private func forgetLater() {
        laterTask?.cancel()
        laterTask = nil
        store.set(later: nil)
    }

    /// The reminder came. `tapped`: the user tapped it (then the band plays however late it is); otherwise its time
    /// came with the app open.
    @discardableResult
    func reminderCame(tapped: Bool) async -> SayBandStart {
        guard let later = store.later else {
            // A late tap on a reminder whose time the app has already let go; never over something that plays.
            guard tapped, playing == nil, !store.clips.isEmpty else { return .empty }
            reminders.cancel()
            return await play(repeatMinutes: missedRepeat)
        }
        guard tapped || isDue(later) else { return .empty }
        reminders.cancel()
        forgetLater()
        return await play(repeatMinutes: later.repeatMinutes)
    }

    /// The app became active: a band whose time has just come begins. One that is long late is let go (its reminder
    /// can still be tapped).
    func cameBack() async {
        guard let later = store.later, later.at <= now() else { return }
        if isDue(later) {
            await reminderCame(tapped: false)
        } else {
            missedRepeat = later.repeatMinutes
            forgetLater()
        }
    }

    private func isDue(_ later: SayLater) -> Bool {
        let late = now().timeIntervalSince(later.at)
        return late >= 0 && late <= Self.lateLimit
    }

    /// With the app open (or awake because something plays), the band begins when the time comes.
    private func watchLater() {
        laterTask?.cancel()
        guard let later = store.later else { return }
        let seconds = max(0, later.at.timeIntervalSince(now()))
        let wait = self.wait
        laterTask = Task { [weak self] in
            await wait(seconds)
            guard !Task.isCancelled, let self else { return }
            await self.cameBack()
        }
    }
}
