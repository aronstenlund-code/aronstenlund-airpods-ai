import AVFAudio
import Foundation
import MediaPlayer
import UIKit

/// D142 (A78): runs one `RepetitionPlayer` in the background with the screen locked.
///
/// - Audio session `.playback` (never `.playAndRecord`): no microphone, no orange dot, AirPods in A2DP (R9).
/// - Calls, Siri and alarms pause; the end of the interruption with `shouldResume` goes on from the same word.
/// - An AirPod out of the ear and AirPods gone (`oldDeviceUnavailable`) pause, never end (R8).
/// - Now Playing shows the question, so the Lock Screen's buttons work as the fallback for every AirPods model.
/// - Every input (`RepetitionInput`) goes to the player; Avsluta in the app is the only end.
@MainActor
@Observable
final class RepetitionSession {
    private(set) var player: RepetitionPlayer?
    /// A105 (D185): a text read aloud. At most one of `player` and `reader` runs.
    private(set) var reader: ReadingPlayer?
    private(set) var drill: Drill?
    /// The last steps, newest last, for the screen's small log line and Diagnostik.
    private(set) var steps: [String] = []

    private let inputs: [any RepetitionInput]
    private let makeSource: @MainActor () -> any RepetitionAudioSource
    private let makeTimer: @MainActor () -> any RepetitionTimer
    private let defaults: UserDefaults
    private let activatesAudioSession: Bool
    private var observers: [NSObjectProtocol] = []
    /// A105: moves the reader's sentence with the sound (the highlight, the Lock Screen, the saved place).
    private var follow: Task<Void, Never>?
    /// A108 (D194): a question played to its end, seconds read aloud, and an exam played through (any exam id).
    @ObservationIgnored var onQuestionPlayed: (@MainActor (UUID) -> Void)?
    @ObservationIgnored var onReadSeconds: (@MainActor (UUID, TimeInterval) -> Void)?
    @ObservationIgnored var onFinished: (@MainActor (UUID) -> Void)?
    /// A108: seconds read since they were last reported (reported every 10 s and at the end, not every tick).
    @ObservationIgnored private var unreportedReading: TimeInterval = 0
    @ObservationIgnored private var lastTick: Date?
    static let followInterval: Duration = .milliseconds(250)

    init(inputs: [any RepetitionInput],
         makeSource: @escaping @MainActor () -> any RepetitionAudioSource = { FileRepetitionAudioSource() },
         makeTimer: @escaping @MainActor () -> any RepetitionTimer = { TaskRepetitionTimer(keepsPlaying: true) },
         defaults: UserDefaults = .standard, activatesAudioSession: Bool = true) {
        self.inputs = inputs
        self.makeSource = makeSource
        self.makeTimer = makeTimer
        self.defaults = defaults
        self.activatesAudioSession = activatesAudioSession
    }

    var isActive: Bool { player?.isRunning == true || reader?.isRunning == true }

    /// A170: where a text was left and when, for the widget.
    func readingProgress(_ drillID: UUID) -> ReadingProgress? { ReadingProgress.load(drillID, defaults) }

    /// A105 (D185, Ke63 §5): the sentence a text was left at, if any ("Fortsätt"); nil after the end.
    func savedSentence(for drill: Drill) -> Int? {
        guard let saved = ReadingProgress.load(drill.id, defaults), let place = saved.place(in: drill.readingTexts),
              place > 0 else { return nil }
        return place
    }

    /// A105 (D185): reads `drill` (a text) from `sentence`. `audio` is asked at every part, so sound that arrives while
    /// it reads is used; a part without sound yet is waited for.
    func startReading(_ drill: Drill, at sentence: Int = 0, tempo: Double = 1, saying: SayOptions? = nil,
                      audio: @escaping @MainActor (Int) -> ReadingAudio?) {
        stop(startingNext: true)
        // A115 (D203): "Säg i AirPods". The text goes round until the time is out; nothing is scheduled, and it only
        // ever plays with the player on the screen.
        self.saying = saying
        readingLap = 1
        // Toby (T36 after K100): the time of the repetition starts with the first sound, not while the sound is still
        // being made ("9:17 kvar" counted down in silence).
        repeatStarted = nil
        let parts = drill.readingParts
        guard parts.contains(where: { !$0.sentences.isEmpty }) else { return }
        if activatesAudioSession { activatePlayback() }
        // A174: a band's stycken are its clips; a text's are its notes' parts (D278).
        let sections = saying?.band.flatMap { ReadingSections.make(parts, starts: $0.starts, titles: $0.titles) }
            ?? ReadingSections.of(drill)
        let reader = ReadingPlayer(parts: parts, audio: audio, source: makeSource(), timer: makeTimer(), startAt: sentence,
                                  sections: sections)
        reader.tempo = tempo
        reader.inPace = saying?.inPace ?? false
        // D335 (Kelly Ke111 §11, replaces A172's step by stycke): 2 presses = the next sentence and 3 = the one
        // before in everything that is read aloud. A band's recordings and videos are stepped as whole clips.
        reader.wholeParts = saying?.band?.files ?? []
        let defaults = self.defaults
        let id = drill.id
        // D335 (Oscar): the place is kept with the sentence's words, so it is found again in a text that was changed.
        let texts = parts.flatMap(\.sentences)
        reader.onProgress = { [weak self] index in
            ReadingProgress.save(id, sentence: index, text: texts.indices.contains(index) ? texts[index] : nil, defaults)
            self?.updateNowPlaying()
        }
        reader.onStep = { [weak self] line in self?.record(line) }
        reader.onFirstSound = { [weak self] in
            guard let self, self.saying?.repeatMinutes != nil else { return }
            self.repeatStarted = self.now()
        }
        reader.onEnd = { [weak self, weak reader] in
            self?.reportReading()
            self?.onFinished?(id)
            // A115 (D203): "Upprepa i 10 min": the text starts over while time is left. The lap that is being read
            // when the time runs out is read to its end, and then it stops.
            // A176 (D287): "Tills jag stoppar" starts over every time, until Stoppa.
            if let self, let reader, self.saying?.untilStopped == true || self.repeatSecondsLeft > 0 {
                self.readingLap += 1
                self.record("Saying: lap \(self.readingLap)")
                reader.startOver()
            }
        }
        self.reader = reader
        self.drill = drill
        for input in inputs {
            input.onEvent = { [weak self] event in self?.press(event) }
            // A172: a text is a player like any other: the Lock Screen's Play never pauses and its Pause never plays.
            (input as? AirPodsRepetitionInput)?.onCommand = { [weak self] command in self?.remote(command) }
            input.begin()
        }
        if activatesAudioSession { installObservers() }
        reader.start()
        releaseHold() // A172: it keeps itself alive from here
        ReadingProgress.save(id, sentence: reader.sentenceIndex, text: reader.currentSentence, defaults)
        startFollowing()
        updateNowPlaying()
    }

    /// A105, Ke63 §3: a tap on a sentence on the screen.
    func read(from sentence: Int) {
        reader?.jump(to: sentence)
        updateNowPlaying()
    }

    /// A105, Ke63 "Börja om".
    func readFromStart() {
        reader?.startOver()
        updateNowPlaying()
    }

    private func startFollowing() {
        follow?.cancel()
        lastTick = Date()
        follow = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.followInterval)
                guard let self, !Task.isCancelled, let reader = self.reader else { return }
                reader.lookForSound() // D335
                reader.followSound()
                self.tick(reading: reader.phase == .reading && !reader.isPaused)
            }
        }
    }

    /// A108: counts the time the text is actually read aloud (not paused, not waiting for sound).
    func tick(reading: Bool, now: Date = Date()) {
        defer { lastTick = now }
        guard reading, let lastTick else { return }
        unreportedReading += min(max(now.timeIntervalSince(lastTick), 0), 5) // a long gap is a suspended app
        if unreportedReading >= 10 { reportReading() }
    }

    private func reportReading() {
        guard unreportedReading > 0, let id = drill?.id else { return }
        let seconds = unreportedReading
        unreportedReading = 0
        onReadSeconds?(id, seconds)
    }

    /// "Fortsätt där du var?": the saved question for this exam, if the last run was this exam.
    func savedIndex(for drill: Drill) -> Int? {
        guard let saved = RepetitionProgress.load(defaults), saved.drillID == drill.id,
              saved.index > 0, saved.index < drill.items.count else { return nil }
        return saved.index
    }

    func start(_ drill: Drill, tracks: [RepetitionTrack], at index: Int = 0) {
        start(drill, count: tracks.count, at: index) { tracks.indices.contains($0) ? tracks[$0] : nil }
    }

    /// `track` is asked at every question, so sound that arrives while the list plays is used (K46 makes it in play
    /// order); a question without sound yet is waited for.
    func start(_ drill: Drill, count: Int, at index: Int = 0, onePressPausesAnswer: Bool = false,
               firstLap: Bool = false, cue: URL? = nil, tempo: Double = 1,
               pauseMusic: (any RepetitionPauseMusic)? = nil, remembersPlace: Bool = true,
               track: @escaping @MainActor (Int) -> RepetitionTrack?) {
        stop(startingNext: true)
        guard count > 0 else { return }
        if activatesAudioSession { activatePlayback() }
        let thinking = ThinkingTime.seconds(questionCount: count, defaults: defaults)
        let player = RepetitionPlayer(count: count, track: track, source: makeSource(), timer: makeTimer(),
                                      thinkingSeconds: thinking, startAt: index)
        player.onePressPausesAnswer = onePressPausesAnswer
        player.isFirstLap = firstLap
        player.tempo = tempo
        player.pauseMusic = pauseMusic
        player.cue = firstLap ? cue : nil
        let defaults = self.defaults
        let id = drill.id
        // A168: a run of the missed questions only does not take the place of the quiz's own "Fortsätt".
        if remembersPlace {
            player.onProgress = { next in RepetitionProgress(drillID: id, index: next, savedAt: Date()).save(defaults) }
        }
        player.onStep = { [weak self] line in self?.record(line) }
        player.onQuestionPlayed = { [weak self] _ in self?.onQuestionPlayed?(id) } // A108
        player.onLapDone = { [weak self] _ in self?.onFinished?(id) }
        self.player = player
        self.drill = drill
        for input in inputs {
            input.onEvent = { [weak self] event in self?.press(event) }
            input.begin()
        }
        if activatesAudioSession { installObservers() }
        player.start()
        releaseHold() // A172
        if remembersPlace { RepetitionProgress(drillID: id, index: player.index, savedAt: Date()).save(defaults) }
        updateNowPlaying()
    }

    /// The phone's own buttons on the playing screen use the same path as AirPods.
    /// A112b (D200): the next or the previous question by hand, while the player waits for a sound.
    func stepQuestion(by delta: Int) {
        player?.stepByHand(delta)
        updateNowPlaying()
    }

    func press(_ event: RepetitionEvent) {
        // A172: going on after iOS paused (a call that ended without `shouldResume`, AirPods back in) needs the
        // audio session active again; the press is what says so.
        if event == .long, let reader, reader.isPaused, reader.pausedBySystem { reactivate() }
        if let player, player.isPaused, player.pausedBySystem { reactivate() }
        player?.handle(event)
        reader?.handle(event)
        updateNowPlaying()
    }

    // MARK: Waiting to begin (A174, D281)

    /// "Om en timme" (D281): Spela was pressed, and what was asked for begins at `until`. Until then the playback
    /// session is on and silence plays in it (as in a waiting player, D148), so iOS keeps the app awake with the
    /// screen locked, and the Lock Screen counts down ("Startar om 59 min"). The user started it, sees it, and can
    /// stop it in the app; nothing plays hidden.
    struct Wait: Equatable, Sendable {
        var began: Date
        var until: Date
        /// What will play ("Ditt band"): the Lock Screen's album line.
        var name: String
        /// Headphones were in when it was asked for: then it does not begin on the phone's speaker.
        var wantsHeadphones: Bool
        /// A176 (D287, Ke103): a clock time was chosen: the Lock Screen says it ("Startar 07:00"), not the minutes.
        var showsClock = false
    }

    private(set) var wait: Wait?
    /// iOS has taken the sound (a call, another app that plays): the silence is paused. The time goes on.
    private(set) var waitInterrupted = false
    @ObservationIgnored private var waitTimer: (any RepetitionTimer)?
    @ObservationIgnored private var waitOver: (@MainActor (Bool) -> Void)?
    /// How often the wait looks at the clock (the Lock Screen's line is written again then).
    nonisolated static let waitTick = 20.0
    /// The time came while iOS held the sound, or with the headphones out: it still begins when that is over, at
    /// most this long after. Later than that nothing begins by itself.
    nonisolated static let waitLateLimit: TimeInterval = 15 * 60
    /// Whether the sound goes to headphones now (AirPods, other Bluetooth, a cord, the car). The tests set their own.
    @ObservationIgnored var hasHeadphones: @MainActor () -> Bool = { RepetitionSession.soundGoesToHeadphones() }

    var isWaiting: Bool { wait != nil }
    var waitSecondsLeft: TimeInterval { wait.map { max(0, $0.until.timeIntervalSince(now())) } ?? 0 }
    /// The time has come, but the headphones it was asked for with are not in.
    var waitsForHeadphones: Bool {
        guard let wait, now() >= wait.until else { return false }
        return wait.wantsHeadphones && !hasHeadphones()
    }

    nonisolated static func soundGoesToHeadphones() -> Bool {
        let privatePorts: Set<AVAudioSession.Port> = [.headphones, .bluetoothA2DP, .bluetoothHFP, .bluetoothLE, .usbAudio, .carAudio]
        return AVAudioSession.sharedInstance().currentRoute.outputs.contains { privatePorts.contains($0.portType) }
    }

    /// Waits until `date` with silence playing, then calls `over(true)`: what was asked for begins, and the silence
    /// goes on until its first sound (the hold, A172). `over(false)`: the wait was given up, long after the time.
    /// It is not called when the wait is cancelled (`cancelWait`, `stop`, or something else is started).
    func waitToBegin(until date: Date, name: String, showsClock: Bool = false, then over: @escaping @MainActor (Bool) -> Void) {
        stop()
        wait = Wait(began: now(), until: date, name: name, wantsHeadphones: hasHeadphones(), showsClock: showsClock)
        waitOver = over
        waitInterrupted = false
        if activatesAudioSession {
            activatePlayback()
            installObservers()
        }
        // The AirPods and the Lock Screen's buttons are the app's while it waits, so the countdown is shown there.
        // A press does nothing: it neither begins early nor stops the wait (an AirPod taken out sends Pause).
        for input in inputs {
            input.onEvent = { [weak self] _ in self?.pressedWhileWaiting() }
            (input as? AirPodsRepetitionInput)?.onCommand = { [weak self] _ in self?.pressedWhileWaiting() }
            input.begin()
        }
        record("waiting to begin in \(Int(date.timeIntervalSince(now()))) s")
        tickWait()
    }

    /// "Avbryt": nothing will begin.
    func cancelWait() {
        guard wait != nil else { return }
        record("wait cancelled")
        endWait(begins: false)
    }

    /// An interruption is over, or the app is open again: the silence goes on, and a time that has come begins.
    func resumeWait(_ why: String = "the app is open") {
        guard wait != nil else { return }
        if waitInterrupted {
            waitInterrupted = false
            reactivate()
            record("wait: \(why), goes on")
        }
        tickWait()
    }

    private func pressedWhileWaiting() {
        record("press while waiting: nothing happens")
        updateNowPlaying()
    }

    private func tickWait() {
        guard let wait, !waitInterrupted else { return }
        let late = now().timeIntervalSince(wait.until)
        if late >= 0 {
            if late > Self.waitLateLimit {
                record("wait given up, \(Int(late)) s after the time")
                let over = waitOver
                endWait(begins: false)
                over?(false)
                return
            }
            if !waitsForHeadphones {
                record("the wait is over: it begins")
                let over = waitOver
                endWait(begins: true)
                over?(true)
                return
            }
        }
        let timer = waitTimer ?? makeTimer()
        waitTimer = timer
        timer.start(seconds: late >= 0 ? Self.waitTick : min(max(-late, 0.05), Self.waitTick)) { [weak self] in self?.tickWait() }
        updateNowPlaying()
    }

    /// `begins`: the silence goes on as the hold for the first sound, and the audio session stays on.
    private func endWait(begins: Bool) {
        guard wait != nil else { return }
        wait = nil
        waitOver = nil
        waitInterrupted = false
        for input in inputs {
            input.end()
            input.onEvent = nil
            (input as? AirPodsRepetitionInput)?.onCommand = nil
        }
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        observers = []
        if activatesAudioSession { MPNowPlayingInfoCenter.default().nowPlayingInfo = nil }
        if begins, let timer = waitTimer {
            hold = timer
            timer.start(seconds: Self.holdSeconds) { [weak self] in self?.releaseHold() }
        } else {
            waitTimer?.cancel()
            if activatesAudioSession, !begins {
                try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            }
        }
        waitTimer = nil
    }

    /// What the Lock Screen says while it waits (D281): "Startar om 59 min", with the time running under it.
    static func waitingNowPlaying(_ wait: Wait, now: Date, held: Bool = false, waitsForHeadphones: Bool = false) -> NowPlaying {
        let total = max(wait.until.timeIntervalSince(wait.began), 1)
        let elapsed = min(max(now.timeIntervalSince(wait.began), 0), total)
        // A176 (D287, Ke103): a chosen clock time is said as the clock time; the last minute is "Startar strax".
        let title = waitsForHeadphones ? SayBandText.waitsForAirPods
            : SayBandText.starts(at: wait.until, now: now, clock: wait.showsClock)
        return NowPlaying(title: title, artist: "EarMind", album: wait.name, elapsed: elapsed, duration: total,
                          rate: held || waitsForHeadphones ? 0 : 1)
    }

    // MARK: Before the first sound (A172)

    /// Spela was pressed and the server is being asked for the sound. The phone may be locked now: the playback
    /// session is on and silence plays (as in a waiting player, D148), at most `holdSeconds`, until the text starts.
    @ObservationIgnored private var hold: (any RepetitionTimer)?
    static let holdSeconds = 60.0
    var isHolding: Bool { hold != nil }

    func holdWhileStarting() {
        guard hold == nil, !isActive else { return }
        if activatesAudioSession { activatePlayback() }
        let timer = makeTimer()
        hold = timer
        timer.start(seconds: Self.holdSeconds) { [weak self] in self?.releaseHold() }
        record("holding for the first sound")
    }

    /// The text started (it plays itself now), or it will not start.
    func releaseHold() {
        guard let hold else { return }
        hold.cancel()
        self.hold = nil
        if activatesAudioSession, !isActive {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }

    /// A172: how many times the audio session was asked for again after iOS had taken it (tests read it).
    private(set) var reactivations = 0

    private func reactivate() {
        reactivations += 1
        if activatesAudioSession { try? AVAudioSession.sharedInstance().setActive(true) }
        record("audio session asked for again")
    }

    /// A172: a remote command to a text, by what it is. Play only starts, Pause only pauses (the Lock Screen's two
    /// buttons, and what the AirPods send when iOS knows what is playing); Toggle is 1 press; Next and Previous step.
    func remote(_ command: RemoteCommand) {
        guard let reader else { press(command.repetitionEvent); return }
        let playing = reader.phase != .atEnd && !reader.isPaused
        switch command {
        case .play where playing, .pause where !playing:
            record("remote \(command.rawValue): already so")
            updateNowPlaying()
        default:
            press(command.repetitionEvent)
        }
    }

    // MARK: Stycken, speed and repeat (A172)

    /// A tap on a stycke in the list (A171): reads from its start.
    func read(fromSection index: Int) {
        reader?.jump(toSection: index)
        updateNowPlaying()
    }

    /// Siri's "Nästa klipp" (A181): the next clip, whatever the clip is (`ReadingPlayer.nextSection`).
    func readNextSection() {
        reader?.nextSection()
        updateNowPlaying()
    }

    /// D340 (1): no sound can be made for the part that is waited for (`ReadingPlayer.pauseForNoSound`).
    func pauseForNoSound() {
        reader?.pauseForNoSound()
        updateNowPlaying()
    }

    /// The own command "igen" (`ReadingPlayer.readAgain`).
    func readAgain() {
        reader?.readAgain()
        updateNowPlaying()
    }

    /// The speed, heard at once in what plays (and kept for the next part).
    func setTempo(_ tempo: Double) {
        reader?.tempo = tempo
        player?.tempo = tempo
        updateNowPlaying()
    }

    /// "Upprepa stycket" on or off for stycke `index` (nil = off).
    func setRepeat(section index: Int?) {
        reader?.setRepeat(section: index)
        updateNowPlaying()
    }

    /// A172 (Kelly Ke98 §7): where a text was left ("Fortsätt vid stycke 3"). Nil when it was never started, was read
    /// to its end, or was left in its very first sentence. Kept in UserDefaults at every sentence, so it is there
    /// after the app was closed.
    ///
    /// D335: it goes on from the sentence it was left in, not from the stycke's beginning, and also in the first
    /// stycke. Before, notes written as one long stycke could never be gone on with (the place was only kept from
    /// the second stycke on), and a long stycke was read again from its top. The stycke is still what is shown.
    struct ResumePoint: Equatable, Sendable {
        /// 0-based.
        var section: Int
        var sectionCount: Int
        /// The sentence to start from: the one that was being read (from its beginning, as after a pause, D164).
        var sentence: Int
        /// The text's sentences, for "Mening 7 av 12" (Kelly Ke111 §3: `sentence + 1` of this).
        var sentenceCount: Int
        var savedAt: Date
    }

    func resumePoint(for drill: Drill) -> ResumePoint? {
        // D335 (Oscar): the sentence is found by its words, so a text that was changed above the place goes on at
        // the same sentence, and one whose sentence is gone begins from the beginning.
        guard let saved = ReadingProgress.load(drill.id, defaults), let place = saved.place(in: drill.readingTexts),
              place > 0 else { return nil }
        let sections = ReadingSections.of(drill)
        guard let index = sections.lastIndex(where: { $0.firstSentence <= place }) else { return nil }
        return ResumePoint(section: index, sectionCount: sections.count, sentence: place,
                           sentenceCount: drill.sentenceCount, savedAt: saved.savedAt)
    }

    /// The text that was listened to last among `drills` and has a place to go on from ("Fortsätt där du slutade").
    func lastResumable(among drills: [Drill]) -> (drill: Drill, point: ResumePoint)? {
        drills.compactMap { drill in resumePoint(for: drill).map { (drill, $0) } }.max { $0.1.savedAt < $1.1.savedAt }
    }

    /// Avsluta.
    /// A115 (D203): how "Säg i AirPods" reads: once, or round and round for some minutes.
    struct SayOptions: Equatable, Sendable {
        /// Nil = once ("En gång"); else "Upprepa i 5, 10, 20 min".
        var repeatMinutes: Int?
        /// A136 (D220.1): "Skriv i takt": slower, and a pause after each phrase. Made on the phone, costs nothing.
        var inPace = false
        /// A174 (D280): a band of clips plays. Its clips are the player's stycken, and the Lock Screen says "Klipp".
        var band: Band?
        /// A176 (D287): "Tills jag stoppar". It starts over every time it ends, with no end, until Stoppa.
        var untilStopped = false

        /// Where each clip begins among the parts that are played, and what it is called.
        struct Band: Equatable, Sendable {
            var starts: [Int]
            var titles: [String]
            /// D335: the parts that are a recording's or a video's own file (no sentences to step by).
            var files: Set<Int> = []
        }
    }

    /// A115: set while a text from "Säg i AirPods" is read (the player then says "Spelar i AirPods" and shows the lap).
    private(set) var saying: SayOptions?
    private(set) var readingLap = 1
    private var repeatStarted: Date?
    /// The clock (tests set it).
    @ObservationIgnored var now: @MainActor () -> Date = { Date() }

    /// D335 (Kelly Ke111 §5): about how many seconds are left of the text that is read, this time through
    /// (`ReadingPlayer.secondsLeft`). Nil when no text is read or nothing can be said.
    var readingSecondsLeft: TimeInterval? { reader?.secondsLeft }

    /// A115: seconds left of the repetition; 0 when it reads once or the time is out.
    var repeatSecondsLeft: TimeInterval {
        guard let minutes = saying?.repeatMinutes else { return 0 }
        guard let repeatStarted else { return Double(minutes) * 60 } // no sound yet: the whole time is left
        return max(0, Double(minutes) * 60 - now().timeIntervalSince(repeatStarted))
    }

    /// A168: what a run of questions heard, kept when it stops (Avsluta), for the summary on Start.
    struct RunSummary: Equatable, Sendable {
        var drill: Drill
        /// Questions played to their end (each once, whatever the laps).
        var heard: Int
        var laps: Int
        /// The questions whose answer was asked for, by their place in `drill.items`.
        var asked: [Int]
    }

    private(set) var lastRun: RunSummary?

    /// A168: the quiz played last and when (one is remembered, for "Fortsätt" and for the order on Start).
    var lastProgress: RepetitionProgress? { RepetitionProgress.load(defaults) }

    func stop() { stop(startingNext: false) }

    /// `startingNext`: something is started right after (the start calls this first). A hold for the first sound
    /// then goes on until that sound plays (`releaseHold`), so the audio session is never off in between: after a
    /// wait with the screen locked (D281), iOS may not let the app turn it on again.
    private func stop(startingNext: Bool) {
        // A174: a wait to begin ends when something else takes the player; its plan is the band's to keep.
        if wait != nil { endWait(begins: false) }
        // A172: a hold for the first sound ends with whatever it waited for.
        let wasHolding = hold != nil
        if !startingNext {
            hold?.cancel()
            hold = nil
        }
        guard player != nil || reader != nil else {
            if wasHolding, !startingNext, activatesAudioSession {
                try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            }
            return
        }
        if let player, let drill, reader == nil {
            lastRun = RunSummary(drill: drill, heard: player.heardQuestions.count, laps: player.lap,
                                 asked: player.askedAnswers.sorted())
        } else {
            lastRun = nil
        }
        saying = nil
        repeatStarted = nil
        readingLap = 1
        reportReading()
        player?.stop()
        player = nil
        follow?.cancel()
        follow = nil
        reader?.stop()
        reader = nil
        drill = nil
        for input in inputs {
            input.end()
            input.onEvent = nil
            (input as? AirPodsRepetitionInput)?.onCommand = nil
        }
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        observers = []
        if activatesAudioSession {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }

    // MARK: iOS

    private func activatePlayback() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .spokenAudio, options: [])
            try session.setActive(true)
            record("audio session .playback active")
        } catch {
            record("audio session failed: \(error.localizedDescription)")
        }
    }

    private func installObservers() {
        let center = NotificationCenter.default
        let session = AVAudioSession.sharedInstance()
        observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification, object: session, queue: .main) { [weak self] note in
            let typeRaw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt ?? UInt.max
            let optionsRaw = note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
            MainActor.assumeIsolated { self?.interruption(typeRaw: typeRaw, optionsRaw: optionsRaw) }
        })
        observers.append(center.addObserver(forName: AVAudioSession.routeChangeNotification, object: session, queue: .main) { [weak self] note in
            let reasonRaw = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt ?? UInt.max
            MainActor.assumeIsolated { self?.routeChanged(reasonRaw: reasonRaw) }
        })
        observers.append(center.addObserver(forName: AVAudioSession.mediaServicesWereResetNotification, object: session, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.mediaServicesReset() }
        })
    }

    func interruption(typeRaw: UInt, optionsRaw: UInt) {
        switch AVAudioSession.InterruptionType(rawValue: typeRaw) {
        case .began?:
            if wait != nil {
                // D281: iOS has taken the sound (a call, another app that plays). The silence is paused; the time goes on.
                waitInterrupted = true
                waitTimer?.cancel()
                record("wait: interrupted, the time goes on")
            }
            player?.systemPaused("interruption")
            reader?.systemPaused("interruption")
        case .ended?:
            if wait != nil { resumeWait("interruption ended") }
            if AVAudioSession.InterruptionOptions(rawValue: optionsRaw).contains(.shouldResume) {
                if activatesAudioSession { try? AVAudioSession.sharedInstance().setActive(true) }
                player?.systemResumed("interruption ended")
                reader?.systemResumed("interruption ended")
            } else {
                record("interruption ended without shouldResume: waits for a press")
            }
        default:
            break
        }
        updateNowPlaying()
    }

    /// A172: iOS restarted its sound services (rare). The open file is dead: the text pauses, keeps its place, and a
    /// press opens the file again.
    func mediaServicesReset() {
        if wait != nil {
            // The silent player is dead: a new one, and the session asked for again.
            waitTimer?.cancel()
            waitTimer = nil
            waitInterrupted = false
            if activatesAudioSession { activatePlayback() }
            tickWait()
        }
        reader?.systemLostSound()
        player?.systemPaused("media services reset")
        record("media services reset: waits for a press")
        updateNowPlaying()
    }

    func routeChanged(reasonRaw: UInt) {
        // An AirPod out of the ear and AirPods gone both arrive as oldDeviceUnavailable (untested on device which).
        if AVAudioSession.RouteChangeReason(rawValue: reasonRaw) == .oldDeviceUnavailable {
            player?.systemPaused("output gone", lostOutput: true) // D366: the screen says why
            reader?.systemPaused("output gone", lostOutput: true)
            updateNowPlaying()
        }
    }

    /// D335 (Kelly Ke111 §5.8 and §11; replaces Ke63 §4.3 and Ke98 §6): what the Lock Screen says while a text is
    /// read aloud, whatever its kind (Säg i AirPods, Läs upp texten, a photo's notes). Title = the text's name, which
    /// never changes, so the Lock Screen does not blink; artist = "EarMind · Mening 3 av 4" (never "Stycke"); album =
    /// the name; the time is the whole text's (`ReadingPlayer.wholeTime`, an estimate until every file has been opened).
    static func readingNowPlaying(_ reader: ReadingPlayer, title: String) -> NowPlaying {
        let count = max(reader.sentenceCount, 1)
        let n = min(reader.sentenceIndex + 1, count)
        let time = reader.wholeTime
        let playing = reader.phase == .reading && !reader.isPaused
        let speed = reader.inPace ? WritingPace.rate : max(RepetitionPlayer.lowestVoiceRate, reader.tempo)
        return NowPlaying(title: title, artist: String(localized: "EarMind · Mening \(n) av \(count)"),
                          album: title, elapsed: time?.elapsed, duration: time?.duration, rate: playing ? speed : 0)
    }

    /// What the Lock Screen says while a text or a band is read (A172, A174, D335).
    struct NowPlaying: Equatable, Sendable {
        var title: String
        var artist: String
        var album: String
        var elapsed: TimeInterval?
        var duration: TimeInterval?
        /// 0 while paused or waiting; else the speed, so the Lock Screen's clock runs as the sound does.
        var rate: Double
    }

    /// A174: `clips`: a band plays. Title = the clip's name, the line under it "EarMind · Klipp 2 av 3", and the time
    /// is the clip's own. D335: a text (no clips) is said as every text is (`readingNowPlaying`).
    static func sayingNowPlaying(_ reader: ReadingPlayer, notes: String, clips: Bool = false) -> NowPlaying {
        guard clips else { return readingNowPlaying(reader, title: notes) }
        let section = reader.currentSection
        let time = reader.sectionTime
        let playing = reader.phase == .reading && !reader.isPaused
        let speed = reader.inPace ? WritingPace.rate : max(RepetitionPlayer.lowestVoiceRate, reader.tempo)
        let number = reader.sectionIndex + 1
        let count = max(reader.sections.count, 1)
        return NowPlaying(title: section?.title ?? notes,
                          artist: "EarMind · " + SayBandText.place(number, of: count),
                          album: notes, elapsed: time?.elapsed, duration: time?.duration, rate: playing ? speed : 0)
    }

    /// The app's mark for the Lock Screen (Ke98 §6 "Bild: appens ikon"); made once.
    private static let artwork: MPMediaItemArtwork? = UIImage(named: "AppMark").map { makeArtwork($0) }

    /// Made outside the main actor: iOS asks for the picture on a queue of its choosing, and a main-actor closure
    /// would trap there (as the remote command handlers did, 2026-11-07).
    nonisolated private static func makeArtwork(_ image: UIImage) -> MPMediaItemArtwork {
        MPMediaItemArtwork(boundsSize: image.size) { _ in image }
    }

    private func updateNowPlaying() {
        if let wait {
            guard activatesAudioSession else { return }
            let shown = Self.waitingNowPlaying(wait, now: now(), held: waitInterrupted, waitsForHeadphones: waitsForHeadphones)
            var info: [String: Any] = [
                MPMediaItemPropertyTitle: shown.title,
                MPMediaItemPropertyArtist: shown.artist,
                MPMediaItemPropertyAlbumTitle: shown.album,
                MPNowPlayingInfoPropertyPlaybackRate: shown.rate,
            ]
            if let elapsed = shown.elapsed, let duration = shown.duration {
                info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = elapsed
                info[MPMediaItemPropertyPlaybackDuration] = duration
            }
            if let artwork = Self.artwork { info[MPMediaItemPropertyArtwork] = artwork }
            MPNowPlayingInfoCenter.default().nowPlayingInfo = info
            return
        }
        if activatesAudioSession, let reader, let drill {
            // D335: one Lock Screen for every text that is read aloud; a band says its clip.
            let shown = Self.sayingNowPlaying(reader, notes: drill.title, clips: saying?.band != nil)
            var info: [String: Any] = [
                MPMediaItemPropertyTitle: shown.title,
                MPMediaItemPropertyArtist: shown.artist,
                MPMediaItemPropertyAlbumTitle: shown.album,
                MPNowPlayingInfoPropertyPlaybackRate: shown.rate,
            ]
            if let elapsed = shown.elapsed, let duration = shown.duration, duration > 0 {
                info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = elapsed
                info[MPMediaItemPropertyPlaybackDuration] = duration
            }
            if let artwork = Self.artwork { info[MPMediaItemPropertyArtwork] = artwork }
            MPNowPlayingInfoCenter.default().nowPlayingInfo = info
            return
        }
        guard activatesAudioSession, let player, let drill else { return }
        let item = drill.items.indices.contains(player.index) ? drill.items[player.index] : nil
        // Kelly Ke49 "Låsskärmen": title = the question, artist = "EarMind · <exam> · 7 av 20".
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: item?.question ?? drill.title,
            MPMediaItemPropertyArtist: String(localized: "EarMind · \(drill.title) · \(player.index + 1) av \(player.count)"),
            MPMediaItemPropertyAlbumTitle: drill.title,
            MPNowPlayingInfoPropertyPlaybackRate: player.isPaused ? 0.0 : 1.0,
        ]
    }

    private func record(_ line: String) {
        steps.append(line)
        if steps.count > 40 { steps.removeFirst(steps.count - 40) }
        if line.hasPrefix("question") || line.hasPrefix("waiting") { updateNowPlaying() }
    }
}

#if DEBUG
extension RepetitionSession {
    /// The Simulator screenshots: a session that shows `drill` without sound, Now Playing or the AirPods.
    func stageForScreenshot(_ drill: Drill, player: RepetitionPlayer) {
        self.player = player
        self.drill = drill
    }

    /// A115's screenshots: a text from "Säg i AirPods" on its third lap of ten minutes.
    func stageSaying(_ drill: Drill, reader: ReadingPlayer, minutes: Int?, lap: Int, waiting: Bool = false) {
        self.reader = reader
        self.drill = drill
        saying = SayOptions(repeatMinutes: minutes)
        readingLap = lap
        // 7:12 left of 10 min; while the first sound is waited for, the whole time is left.
        repeatStarted = minutes == nil || waiting ? nil : now().addingTimeInterval(-168)
    }

    /// A106's screenshots: a text being read, without sound, Now Playing or the AirPods.
    func stageForScreenshot(_ drill: Drill, reader: ReadingPlayer) {
        self.reader = reader
        self.drill = drill
    }
}
#endif
