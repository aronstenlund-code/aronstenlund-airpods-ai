import Foundation

/// Ke111 §5–§6 (D335, Kelly's review `docs/design/genomgang-1-1.md`): the one player for every text that is read
/// aloud (Säg i AirPods, Läs upp texten, a photo's notes) and its card on Start. What they say and where the line
/// stands is decided here and tested without views (`Ke111PlayerTests`). The sound itself is the core's.
@MainActor
enum PlayerLook {
    // MARK: The state under the title

    enum State: Equatable {
        case playing, paused, done
        /// The first sound is being made or fetched.
        case makingSound
        /// The sound is not coming (the voice service is out, no network): the text is read on the screen and the
        /// sentence is moved by hand. Nothing says that it plays.
        case byHand
    }

    static func state(atEnd: Bool, paused: Bool, waiting: Bool, soundIsNotComing: Bool) -> State {
        if atEnd { return .done }
        if waiting, soundIsNotComing { return .byHand }
        if paused { return .paused }
        return waiting ? .makingSound : .playing
    }

    /// "Spelar i AirPods" / "Pausad" / "Klart". While the phone's own voice reads the player says so (Ke111 §11): it
    /// is why it sounds different.
    static func word(_ state: State, phoneVoice: Bool = false) -> String {
        switch state {
        case .playing: phoneVoice ? SayText.playingLine(voice: SayText.phoneVoiceName) : SayText.playingLine(voice: nil)
        case .paused: String(localized: "Pausad")
        case .done: String(localized: "Klart")
        case .makingSound: String(localized: "Gör ljudet …")
        case .byHand: String(localized: "Spelar inte")
        }
    }

    /// Ke111 §15 (Kelly): with the largest text the top has the text's name, and the state only when the buttons do
    /// not already say it: the sound is being made, it is not coming, or the phone's own voice reads (why it sounds
    /// different, §11). Playing, paused and done are seen on the button and on the screen.
    static func largeTextShowsState(_ state: State, phoneVoice: Bool) -> Bool {
        switch state {
        case .playing: phoneVoice
        case .paused, .done: false
        case .makingSound, .byHand: true
        }
    }

    // MARK: Under the line

    /// Left: "Mening 3 av 4"; a band is "Klipp 2 av 3"; a text that goes round is "Varv 3". Never "Stycke".
    /// `sentence` is 0-based.
    static func place(clip: (clip: Int, of: Int)?, lap: Int?, sentence: Int, count: Int) -> String {
        if let clip { return SayBandText.place(clip.clip, of: clip.of) }
        let total = max(count, 1)
        let place = SayStartText.sentence(min(max(sentence, 0) + 1, total), of: total)
        // Ke111 §13 (Kelly, 17 Dec): the sentence stands first and the round after it, as on the card.
        if let lap { return place + " · " + String(localized: "Varv \(lap)") }
        return place
    }

    /// Ke111 §13–§14 (Kelly): what an exam's pause says about where it goes on. The sound goes on from the start of
    /// the sentence (D164). A question is one sentence, so that is "frågan". An answer of one sentence is "svaret".
    /// In an answer of several sentences it is the sentence that is read again, not the answer, so there the word
    /// is "meningen": the screen says what happens.
    enum ExamResume: Equatable, Sendable { case question, answer, sentence }

    static func examResume(readingAnswer: Bool, answerSentences: Int) -> ExamResume {
        guard readingAnswer else { return .question }
        return answerSentences <= 1 ? .answer : .sentence
    }

    /// How many sentences the answer that is read has, as the player counts them when it goes on after a pause
    /// (`RepetitionTrack.longSentenceStart`): the server's sentence times, or without them the start and the short
    /// answer's end. The short answer is the long file up to its end. Not known: two, the careful word.
    static func answerSentences(short: Bool, track: RepetitionTrack?) -> Int {
        guard let track else { return 2 }
        var shortEnd: TimeInterval?
        if case .prefix(let end) = track.short, end.isFinite, end > 0 { shortEnd = end }
        var starts = track.longSentenceStarts
        if starts.isEmpty { starts = [0] + (shortEnd.map { [$0] } ?? []) }
        if short, let shortEnd { return max(1, starts.filter { $0 < shortEnd - 0.05 }.count) }
        return max(1, starts.count)
    }

    /// Right: "0:21 kvar". Of the text when it is read once (nil when nothing can be said: no number is made up),
    /// of the chosen time when it goes round for a time ("sista varvet" when the time is out and the round is read
    /// to its end). Nothing until it is stopped, and nothing at the end.
    static func timeLeft(atEnd: Bool, untilStopped: Bool, repeats: Bool, repeatLeft: TimeInterval, onceLeft: TimeInterval?) -> String? {
        if atEnd || untilStopped { return nil }
        if repeats { return repeatLeft > 0 ? left(repeatLeft) : String(localized: "sista varvet") }
        return onceLeft.map { left($0) }
    }

    private static func left(_ seconds: TimeInterval) -> String { String(localized: "\(SayText.clock(seconds)) kvar") }

    // MARK: The line

    /// How far the thin line has come, 0…1. By the text's own time when a file is open (`ReadingPlayer.wholeTime`),
    /// else by the sentences before the one that is read. Full at the end.
    static func fraction(atEnd: Bool, sentence: Int, count: Int, time: (elapsed: TimeInterval, duration: TimeInterval)?) -> Double {
        if atEnd { return 1 }
        if let time, time.duration > 0 { return min(max(time.elapsed / time.duration, 0), 1) }
        guard count > 0 else { return 0 }
        return Double(min(max(sentence, 0), count)) / Double(count)
    }

    // MARK: The presses

    /// What the AirPods' presses do now, in three short words (Ke111 §5.5, §11: two presses are the next sentence
    /// and three the one before, in every text).
    static func presses(paused: Bool, byHand: Bool) -> [(event: RepetitionEvent, dots: Int, title: String)] {
        let next: (event: RepetitionEvent, dots: Int, title: String) = (.short, 2, String(localized: "Nästa"))
        let previous: (event: RepetitionEvent, dots: Int, title: String) = (.pauseToggle, 3, String(localized: "Förra"))
        if byHand { return [next, previous] } // nothing plays, so there is nothing to pause
        return [(event: .long, dots: 1, title: paused ? String(localized: "Fortsätt") : String(localized: "Paus")), next, previous]
    }

    // MARK: The words

    /// Above the buttons while it is paused (D164: it goes on from the sentence's beginning).
    static var resumesLine: String { String(localized: "Fortsätter från början av meningen.") }
    /// D340 (Angela Schrute's D346): no sound could be made, not even by the phone's own voice. The ear was told
    /// "Ljudet gick inte att göra. Öppna EarMind." and the text is paused; the screen says what to do now (one
    /// press, or the play button, tries again). The card on Start has room for the first half only.
    static var noSoundLine: String { String(localized: "Ljudet kunde inte göras. Tryck på spela för att försöka igen.") }
    static var noSoundShort: String { String(localized: "Ljudet kunde inte göras") }
    /// What stands above the buttons while the text is paused: why, when the sound is the reason; else where it
    /// goes on from.
    static func pausedLine(noSound: Bool, lostOutput: Bool = false) -> String {
        lostOutput ? lostOutputLine : noSound ? noSoundLine : resumesLine
    }
    /// D366: iOS paused because the sound's way went (AirPods disconnected, or one taken out; Schrute's note). The
    /// words say what was heard, not why, so they are right either way.
    static var lostOutputTitle: String { String(localized: "Ljudet till dina AirPods försvann.") }
    /// Kelly §25b: under the exam player's line, what to do (not "press the AirPods", which are what went).
    static var lostOutputNext: String { String(localized: "Sätt tillbaka dem och tryck en gång för att fortsätta.") }
    static var lostOutputLine: String { String(localized: "Ljudet till dina AirPods försvann. Tryck på spela när de är tillbaka.") }
    static var endTitle: String { String(localized: "Slut på texten") }
    static func endLine(title: String) -> String { String(localized: "Du har lyssnat på hela \(title).") }
    /// VoiceOver's word for the arrow that takes the player down while the text plays on.
    static var hide: String { String(localized: "Göm spelaren") }

    // MARK: The AirPods' presses, said when they are needed (§10b)

    /// Ke111 §10b: "Styr med dina AirPods" is a screen to read before anything is heard, so a text starts without
    /// it; the row of presses under the player's buttons says what they do (Kelly §19.4: no line above it). The questions of an exam keep the
    /// check before the first start: their presses choose the answer, which nothing on the player's screen can teach
    /// in a row.
    static func checksControlsFirst(isText: Bool, checked: Bool) -> Bool { !isText && !checked }

    // MARK: The card on Start (§6)

    /// "Mening 4 av 12 · 0:21 kvar"; a band's clip is "Klipp 2 av 3". That the phone's own voice reads is said: it
    /// is why it sounds different (Toby's T64).
    /// A text that goes round for a chosen time says the round too ("Mening 2 av 2 · Varv 3 · 7:04 kvar", Ke111
    /// §12): the time is the chosen time's, not the two sentences'.
    static func cardLine(clip: (clip: Int, of: Int)?, sentence: Int, count: Int, lap: Int? = nil, timeLeft: String?, phoneVoice: Bool,
                         paused: Bool, noSound: Bool = false) -> String {
        if noSound, paused { return noSoundShort } // D340: why it stands still is the news, not where
        var words = [place(clip: clip, lap: nil, sentence: sentence, count: count)]
        if let lap, clip == nil { words.append(String(localized: "Varv \(lap)")) }
        if let timeLeft { words.append(timeLeft) }
        if phoneVoice { words.append(SayText.phoneVoiceName) }
        return words.joined(separator: " · ") + (paused ? String(localized: " · pausad") : "")
    }
}
