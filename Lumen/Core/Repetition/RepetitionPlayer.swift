import Foundation
import Observation

/// D142 (A78): the repetition mode's player. No microphone, no speech recognition, only files and presses.
///
/// The flow: question → thinking time → next question. A press during a question or its thinking time plays the
/// chosen answer (1 = long A+, 2 = short), then the next question. A press during an answer starts that kind of
/// answer for the same question again (2 during the long answer = the short one from the start, and the other way).
/// 3 presses pause; while paused **every** press goes on from the same word (D143). After the last question the list
/// starts again in exactly the same order. The player never ends by itself: only `stop()` (Avsluta on the phone).
///
/// A question whose sound the server has not made yet (K46 makes them in play order) is waited for in silence
/// (`waitingForAudio`, Kelly Ke49 "Gör ljud …"), so Starta prov works as soon as the first question has its sound.
@MainActor
@Observable
final class RepetitionPlayer {
    enum AnswerKind: String, Equatable, Sendable { case long, short }

    enum Phase: Equatable, Sendable {
        case idle
        case question(Int)
        case thinking(Int)
        case answer(Int, AnswerKind)
        /// The question's sound is not made yet; looked for again every `audioRetrySeconds`.
        case waitingForAudio(Int)
    }

    private(set) var phase: Phase = .idle
    private(set) var isPaused = false
    /// The question being asked (0-based), also during its answer and thinking time.
    private(set) var index: Int
    /// Laps played through the whole list (R5d).
    private(set) var lap = 0
    /// A168 (Deangelo 2026-11-27): the questions played to their end, and those whose answer was asked for with a
    /// press. The summary after Avsluta says how many were heard, and offers the asked ones again.
    private(set) var heardQuestions: Set<Int> = []
    private(set) var askedAnswers: Set<Int> = []
    /// Why it paused: a press, or iOS (call, Siri, an AirPod out). Only iOS's own pause comes back by itself.
    private(set) var pausedBySystem = false
    /// D366 (Fable): paused because the sound's way out went (iOS's `oldDeviceUnavailable`: AirPods gone, and
    /// possibly an AirPod out of the ear; untested on device which). Only for a pause iOS made for that reason; any
    /// other pause, Fortsätt, a jump or Avsluta makes it false. The sound itself does nothing new.
    var pausedForLostOutput: Bool { isPaused && pausedBySystem && lostOutput }
    private var lostOutput = false
    /// When the thinking time began (the screen's ring counts down from it).
    private(set) var thinkingStarted: Date?

    /// The number of questions.
    let count: Int
    let thinkingSeconds: Double
    /// Spec §3, AirPods 1/2 (one function per earbud, no triple press): 1 press during an answer pauses instead of
    /// starting the long answer again. Set from the AirPods check (`ControlCheck.usesEarbudLayout`).
    var onePressPausesAnswer = false
    /// Kelly N1: a new user's first lap. The screen says "Tryck på AirPods för svaret", and `cue` ("Tryck en gång för
    /// svaret.") plays once after the first thinking time that passes without a press.
    var isFirstLap = false
    var cue: URL?
    /// A84 (D151, D152): the chosen tempo. The voice plays at `max(0.7, tempo)`; below 0.70 the rest of the time is
    /// silence after each file, so a file takes as long as the chosen tempo says. (At sentence ends once K46 gives
    /// the sentences' times.)
    var tempo: Double = 1
    /// A91 (D164): what plays while the user has paused (3 presses). Nil: a quiet pause.
    var pauseMusic: (any RepetitionPauseMusic)?

    static let lowestVoiceRate = 0.7

    /// Seconds of silence after a stretch of `seconds` of sound at normal speed.
    static func extraPause(seconds: TimeInterval, tempo: Double) -> TimeInterval {
        guard tempo > 0, tempo < lowestVoiceRate, seconds.isFinite, seconds > 0 else { return 0 }
        return seconds / tempo - seconds / lowestVoiceRate
    }
    /// Called after every step with the index to come back to (R8: "Fortsätt där du var?").
    var onProgress: (@MainActor (Int) -> Void)?
    /// Every step as one line, for the log and the Simulator tests.
    var onStep: (@MainActor (String) -> Void)?
    /// A108 (D194): a question was played to its end (3 a day make the day count).
    var onQuestionPlayed: (@MainActor (Int) -> Void)?
    /// A108: the whole list was played through (the first time this is when D194 asks about reminders).
    var onLapDone: (@MainActor (Int) -> Void)?

    static let audioRetrySeconds = 1.0

    private let trackAt: @MainActor (Int) -> RepetitionTrack?
    private let source: any RepetitionAudioSource
    private let timer: any RepetitionTimer
    private var current: (any RepetitionAudioPlayer)?
    /// Files that would not open in a row; a whole lap of them stops the loop instead of spinning.
    private var failuresInARow = 0

    init(count: Int, track: @escaping @MainActor (Int) -> RepetitionTrack?, source: any RepetitionAudioSource,
         timer: any RepetitionTimer, thinkingSeconds: Double, startAt: Int = 0) {
        self.count = count
        self.trackAt = track
        self.source = source
        self.timer = timer
        self.thinkingSeconds = thinkingSeconds
        self.index = count == 0 ? 0 : min(max(startAt, 0), count - 1)
    }

    /// All tracks known up front (the tests, the iPhone-voice mock).
    convenience init(tracks: [RepetitionTrack], source: any RepetitionAudioSource, timer: any RepetitionTimer,
                     thinkingSeconds: Double, startAt: Int = 0) {
        self.init(count: tracks.count, track: { tracks.indices.contains($0) ? tracks[$0] : nil },
                  source: source, timer: timer, thinkingSeconds: thinkingSeconds, startAt: startAt)
    }

    var isRunning: Bool { phase != .idle }

    func start() {
        guard count > 0, phase == .idle else { return }
        step("start at \(index + 1) of \(count), thinking \(thinkingSeconds) s")
        playQuestion(index)
    }

    /// Avsluta: the only way the repetition ends.
    func stop() {
        timer.cancel()
        current?.stop()
        current = nil
        phase = .idle
        isPaused = false
        pausedBySystem = false
        thinkingStarted = nil
        step("stop")
    }

    /// A112b (D200, Kelly U4): reading aloud is off, so the question and its answer are read on the screen and the
    /// user goes to the next or the previous question by hand. Only while the player waits for a sound; a question
    /// that plays is never skipped (D142). Goes round the list like the laps do; no lap and no practice is counted.
    func stepByHand(_ delta: Int) {
        guard count > 0, case .waitingForAudio = phase else { return }
        timer.cancel()
        isPaused = false
        let target = ((index + delta) % count + count) % count
        step("by hand → question \(target + 1)")
        onProgress?(target)
        playQuestion(target)
    }

    // MARK: Presses

    func handle(_ event: RepetitionEvent) {
        guard isRunning else { return }
        if isPaused {
            // D143: under paus fortsätter alla tryck från samma ord.
            resume(by: "press \(event.rawValue)")
            return
        }
        if case .waitingForAudio = phase {
            // Nothing to answer yet: only a pause means something.
            if event == .pauseToggle { pause(bySystem: false) }
            return
        }
        switch event {
        case .pauseToggle:
            pause(bySystem: false)
        case .long:
            if onePressPausesAnswer, case .answer = phase {
                pause(bySystem: false)
            } else {
                playAnswer(index, .long)
            }
        case .short:
            playAnswer(index, .short)
        }
    }

    // MARK: iOS

    /// A call, Siri, an alarm, an AirPod out of the ear or AirPods gone: pause, never end.
    func systemPaused(_ why: String, lostOutput: Bool = false) {
        guard isRunning, !isPaused else { return }
        step("system pause: \(why)")
        pause(bySystem: true)
        self.lostOutput = lostOutput
    }

    #if DEBUG
    /// D366: the picture scene "AirPods kopplades ifrån" (Debug only).
    func stagePausedForLostOutput() {
        isPaused = true
        pausedBySystem = true
        lostOutput = true
    }
    #endif

    /// An interruption ended with `shouldResume`: only a pause iOS made comes back by itself.
    func systemResumed(_ why: String) {
        guard isRunning, isPaused, pausedBySystem else { return }
        resume(by: "system: \(why)")
    }

    // MARK: Steps

    private func playQuestion(_ i: Int) {
        index = i
        thinkingStarted = nil
        guard let track = trackAt(i) else {
            if phase != .waitingForAudio(i) { step("waiting for the sound of question \(i + 1)") }
            phase = .waitingForAudio(i)
            timer.start(seconds: Self.audioRetrySeconds) { [weak self] in
                guard let self, self.phase == .waitingForAudio(i), !self.isPaused else { return }
                self.playQuestion(i)
            }
            return
        }
        phase = .question(i)
        step("question \(i + 1)")
        play(track.question, until: nil) { [weak self] in self?.questionEnded(i) }
    }

    private func questionEnded(_ i: Int) {
        guard phase == .question(i) else { return }
        heardQuestions.insert(i) // A168
        onQuestionPlayed?(i)
        current = nil
        startThinking(i)
    }

    private func startThinking(_ i: Int) {
        phase = .thinking(i)
        thinkingStarted = Date()
        step("thinking \(i + 1)")
        timer.start(seconds: thinkingSeconds) { [weak self] in
            guard let self, self.phase == .thinking(i), !self.isPaused else { return }
            if self.isFirstLap, self.lap == 0, let cue = self.cue {
                // Kelly N1: once, so the next question does not sound like a skipped answer.
                self.cue = nil
                self.step("cue: press for the answer")
                self.play(cue, until: nil) { [weak self] in
                    guard let self, self.phase == .thinking(i) else { return }
                    self.current = nil
                    self.next()
                }
                return
            }
            self.next()
        }
    }

    private func playAnswer(_ i: Int, _ kind: AnswerKind) {
        guard let track = trackAt(i) else { return }
        timer.cancel()
        current?.stop()
        current = nil
        thinkingStarted = nil
        phase = .answer(i, kind)
        askedAnswers.insert(i) // A168: the user pressed for this answer
        step("\(kind.rawValue) answer \(i + 1)")
        let done: @MainActor () -> Void = { [weak self] in
            guard let self, self.phase == .answer(i, kind) else { return }
            self.current = nil
            self.next()
        }
        switch (kind, track.short) {
        case (.long, _):
            play(track.long, until: nil, then: done)
        case (.short, .prefix(let end)):
            play(track.long, until: end.isFinite ? end : nil, then: done)
        case (.short, .file(let url)):
            play(url, until: nil, then: done)
        }
    }

    private func next() {
        let following = (index + 1) % count
        if following == 0 {
            lap += 1
            step("lap \(lap) done, from question 1 again")
            onLapDone?(lap)
        }
        onProgress?(following)
        playQuestion(following)
    }

    private func play(_ url: URL, until: TimeInterval?, then done: @escaping @MainActor () -> Void) {
        current?.stop()
        do {
            let player = try source.player(for: url)
            failuresInARow = 0
            player.rate = Float(max(Self.lowestVoiceRate, tempo))
            let pause = Self.extraPause(seconds: until ?? player.duration, tempo: tempo)
            if pause > 0 {
                // D152: the slow tempo's rest as silence after the file (the timer keeps the app awake).
                player.onFinish = { [weak self] in
                    guard let self else { return }
                    self.timer.start(seconds: pause) { done() }
                }
            } else {
                player.onFinish = done
            }
            current = player
            player.play(until: until)
        } catch {
            failuresInARow += 1
            step("could not open \(url.lastPathComponent): \(error.localizedDescription)")
            current = nil
            guard failuresInARow < max(count * 2, 2) else {
                // Nothing plays at all: wait as long as a question takes instead of spinning, never end by itself.
                timer.start(seconds: 30) { [weak self] in self?.failuresInARow = 0; done() }
                return
            }
            timer.start(seconds: 1) { done() }
        }
    }

    private func pause(bySystem: Bool) {
        isPaused = true
        pausedBySystem = bySystem
        lostOutput = false
        timer.cancel()
        current?.pause()
        step(bySystem ? "paused by iOS" : "paused")
        // D164: the user's own pause is music time (never during a call or Siri).
        if !bySystem, let pauseMusic, pauseMusic.isAvailable {
            pauseMusic.start()
            step("pause music on")
        }
    }

    private func resume(by why: String) {
        let byUser = !pausedBySystem
        isPaused = false
        pausedBySystem = false
        pauseMusic?.stop()
        step("go on (\(why))")
        // D164: after the user's pause, from the start of the sentence (iOS's own short pause goes on from the word).
        if byUser, let current { current.seek(to: sentenceStart(at: current.currentTime)) }
        switch phase {
        case .idle:
            break
        case .thinking(let i):
            // The thinking time starts over: a whole pause has passed.
            startThinking(i)
        case .waitingForAudio(let i):
            playQuestion(i)
        case .question, .answer:
            if let current {
                current.play(until: untilForCurrentPhase())
            } else if case .question(let i) = phase {
                playQuestion(i)
            } else {
                next()
            }
        }
    }

    /// The sentence the current file was in: a question is one sentence; an answer has the long file's sentences.
    private func sentenceStart(at time: TimeInterval) -> TimeInterval {
        guard case .answer(let i, _) = phase, let track = trackAt(i) else { return 0 }
        return track.longSentenceStart(at: time)
    }

    private func untilForCurrentPhase() -> TimeInterval? {
        guard case .answer(let i, .short) = phase, let track = trackAt(i), case .prefix(let end) = track.short,
              end.isFinite else { return nil }
        return end
    }

    private func step(_ line: String) {
        Log.repetition.info("Repetition: \(line, privacy: .public)")
        onStep?(line)
    }
}

#if DEBUG
extension RepetitionPlayer {
    /// The Simulator screenshots (Kelly Ke49 §7): the player in a given state, without sound or timers.
    func stageForScreenshot(_ phase: Phase, index: Int, lap: Int = 0, paused: Bool = false) {
        self.phase = phase
        self.index = index
        self.lap = lap
        self.isPaused = paused
        // A picture taken seconds later still shows the ring 2 s in (the view clamps to the thinking time).
        if case .thinking = phase { thinkingStarted = .distantFuture }
    }
}
#endif
