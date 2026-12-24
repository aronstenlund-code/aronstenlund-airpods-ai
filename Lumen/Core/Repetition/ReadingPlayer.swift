import Foundation
import Observation

/// D185 (A105): a part of a read-aloud text as the screen shows it: a heading (one sentence) or a paragraph.
struct ReadingParagraph: Equatable, Sendable {
    var sentences: [String]
    var isHeading: Bool = false
    /// D341: the rest of the paragraph before it, in a file of its own. The screen shows the two as one paragraph,
    /// and they are one stycke.
    var continues: Bool = false
}

/// A172 (D276, Kelly Ke98 §5–§7): a "stycke" of one's notes, as the list, the presses and the Lock Screen count them.
/// A heading belongs to the paragraph after it (it is that stycke's title); a paragraph without a heading of its own
/// is a stycke named by its first words.
struct ReadingSection: Equatable, Sendable {
    /// The parts (files) it is made of: a heading and its paragraph, or one paragraph.
    var parts: ClosedRange<Int>
    /// Its first sentence, counted through the whole text.
    var firstSentence: Int
    var sentenceCount: Int
    /// The heading, or the first words (at most `ReadingSections.titleLimit` characters).
    var title: String
    var hasHeading: Bool
}

enum ReadingSections {
    static let titleLimit = 40

    /// The stycken of a text whose beginnings are known (A171: `Drill.noteStarts`, the part each stycke begins at,
    /// and its title from the notes' own split). Nil when the beginnings do not fit the parts.
    static func make(_ parts: [ReadingParagraph], starts: [Int], titles: [String]? = nil) -> [ReadingSection]? {
        guard !parts.isEmpty, starts.first == 0, zip(starts, starts.dropFirst()).allSatisfy({ $0 < $1 }),
              let last = starts.last, last < parts.count else { return nil }
        var sections: [ReadingSection] = []
        var sentence = 0
        for (index, start) in starts.enumerated() {
            let end = index + 1 < starts.count ? starts[index + 1] : parts.count
            let group = parts[start..<end]
            let count = group.reduce(0) { $0 + $1.sentences.count }
            defer { sentence += count }
            guard count > 0 else { continue }
            let named = titles.flatMap { $0.indices.contains(index) && !$0[index].isEmpty ? $0[index] : nil }
            let first = group.first { !$0.sentences.isEmpty }?.sentences.joined(separator: " ") ?? ""
            sections.append(ReadingSection(parts: start...(end - 1), firstSentence: sentence, sentenceCount: count,
                                           title: named ?? title(first), hasHeading: parts[start].isHeading))
        }
        return sections
    }

    /// The stycken of a text. Parts without a sentence belong to no stycke.
    static func make(_ parts: [ReadingParagraph]) -> [ReadingSection] {
        var sections: [ReadingSection] = []
        var sentence = 0
        /// The stycke being built is only headings so far: the next paragraph belongs to it.
        var openHeading = false
        for (index, part) in parts.enumerated() where !part.sentences.isEmpty {
            if part.continues, !sections.isEmpty {
                // D341: the rest of the paragraph before it belongs to the same stycke.
                sections[sections.count - 1].parts = sections[sections.count - 1].parts.lowerBound...index
                sections[sections.count - 1].sentenceCount += part.sentences.count
            } else if !part.isHeading, openHeading, !sections.isEmpty {
                sections[sections.count - 1].parts = sections[sections.count - 1].parts.lowerBound...index
                sections[sections.count - 1].sentenceCount += part.sentences.count
                openHeading = false
            } else if part.isHeading, openHeading, !sections.isEmpty {
                // A heading right after a heading: the same stycke, named by the first.
                sections[sections.count - 1].parts = sections[sections.count - 1].parts.lowerBound...index
                sections[sections.count - 1].sentenceCount += part.sentences.count
            } else {
                let text = part.sentences.joined(separator: " ")
                sections.append(ReadingSection(parts: index...index, firstSentence: sentence, sentenceCount: part.sentences.count,
                                               title: title(text), hasHeading: part.isHeading))
                openHeading = part.isHeading
            }
            sentence += part.sentences.count
        }
        return sections
    }

    /// The first words, cut at a word when longer than the limit.
    static func title(_ text: String) -> String {
        let clean = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard clean.count > titleLimit else { return clean }
        var cut = String(clean.prefix(titleLimit))
        if let space = cut.lastIndex(of: " "), cut.distance(from: cut.startIndex, to: space) > titleLimit / 2 {
            cut = String(cut[..<space])
        }
        return cut.trimmingCharacters(in: CharacterSet(charactersIn: " ,;:–-")) + "…"
    }
}

extension ReadingSections {
    /// The stycken of a saved text, the same for the list, the presses, the Lock Screen and "Fortsätt" (D278).
    /// A said text's are its notes' parts (A171, `Drill.noteParts`: a blank line or a heading begins one, a list
    /// stays together), also for a text of one part and for texts from before. A text read from the server has
    /// heading parts of its own.
    static func of(_ drill: Drill) -> [ReadingSection] {
        let parts = drill.readingParts
        if drill.said == true {
            let notes = drill.noteParts
            // D341: the notes count lines; a line split by the server is two parts.
            let starts = notes.map { drill.firstPart(ofLine: $0.lines.lowerBound) }
            if let given = make(parts, starts: starts, titles: notes.map(\.title)) { return given }
        }
        return make(parts)
    }
}

/// D185, K70: a part's downloaded file and where each of its sentences starts and ends in it (seconds at normal
/// speed, from the server's `audio.text.sentences`).
struct ReadingAudio: Equatable, Sendable {
    var url: URL
    var times: [ClosedRange<TimeInterval>]
    /// A136 (D220.1): where each spoken word starts and ends, for "Skriv i takt". Empty for a file without them.
    var words: [ClosedRange<TimeInterval>] = []

    /// Where sentence `i` starts. K70 promises as many times as sentences; a missing one starts at the last known
    /// start (never past the file), so a short list can only replay, never skip.
    func start(of i: Int) -> TimeInterval {
        guard !times.isEmpty else { return 0 }
        return times[min(max(i, 0), times.count - 1)].lowerBound
    }
}

/// A136 (D220.1): "Skriv i takt". The text is read a little slower and stops after every phrase of 3–6 spoken words,
/// so one has time to write it down. It is made on the phone from the word times the server keeps with the sound,
/// so it costs nothing and needs no new sound. A file without word times stops after every sentence instead.
enum WritingPace {
    /// The voice's speed (D220.1).
    static let rate: Double = 0.85
    static let phrase = 3...6

    /// Where the sound stops, and how many words were just said.
    struct Stop: Equatable, Sendable {
        var time: TimeInterval
        var words: Int
    }

    struct Plan: Equatable, Sendable {
        /// The stops inside the file, in order.
        var stops: [Stop]
        /// The words after the last stop: the pause after the file's end.
        var tailWords: Int
    }

    /// The silence after a phrase: a second, and a little more than half a second per word (never over 8 s).
    static func pause(words: Int) -> Double { min(8, 1 + 0.6 * Double(max(words, 1))) }

    /// How many words each phrase of a sentence of `count` words gets. With pauses between the words (commas), a
    /// phrase ends there when it has at least three words and at least three are left; else at six. Seven or eight
    /// words are shared in two, so no phrase is under three (a sentence under three words is one phrase).
    static func phrases(count: Int, gaps: [TimeInterval] = []) -> [Int] {
        var result: [Int] = []
        var n = 0
        var total = count // the words from the phrase's first to the sentence's last
        for i in 0..<count {
            n += 1
            let left = count - i - 1
            if left == 0 { result.append(n); break }
            guard n >= phrase.lowerBound, left >= phrase.lowerBound else { continue }
            let comma = gaps.indices.contains(i) && gaps[i] >= 0.15
            let forced = total > 8 ? n == phrase.upperBound : (total > phrase.upperBound && n == (total + 1) / 2)
            if comma || forced {
                result.append(n)
                n = 0
                total = left
            }
        }
        return result
    }

    /// The plan for one file. `sentenceWords` is the number of words in each sentence's text, used when the file has
    /// no word times.
    static func plan(words: [ClosedRange<TimeInterval>], sentences: [ClosedRange<TimeInterval>], sentenceWords: [Int]) -> Plan {
        guard !words.isEmpty else {
            // No word times: a stop between the sentences.
            let known = min(sentences.count, sentenceWords.count)
            guard known > 1 else { return Plan(stops: [], tailWords: sentenceWords.reduce(0, +)) }
            let stops = (0..<known - 1).map { Stop(time: (sentences[$0].upperBound + sentences[$0 + 1].lowerBound) / 2, words: sentenceWords[$0]) }
            return Plan(stops: stops, tailWords: sentenceWords[(known - 1)...].reduce(0, +))
        }
        // The words of each sentence: a word belongs to the first sentence that ends after its middle.
        var groups: [[Int]] = []
        var sentence = 0
        for (i, word) in words.enumerated() {
            let middle = (word.lowerBound + word.upperBound) / 2
            var moved = false
            while sentence < sentences.count - 1, middle > sentences[sentence].upperBound {
                sentence += 1
                moved = true
            }
            if groups.isEmpty || moved { groups.append([i]) } else { groups[groups.count - 1].append(i) }
        }
        var stops: [Stop] = []
        var tail = 0
        for group in groups {
            let gaps = zip(group, group.dropFirst()).map { max(0, words[$1].lowerBound - words[$0].upperBound) }
            var at = 0
            for size in phrases(count: group.count, gaps: gaps) {
                at += size
                let last = group[at - 1]
                if last + 1 < words.count {
                    stops.append(Stop(time: (words[last].upperBound + words[last + 1].lowerBound) / 2, words: size))
                } else {
                    tail = size
                }
            }
        }
        return Plan(stops: stops, tailWords: tail)
    }
}

/// D185 (A105): where a text was left, per text ("Fortsätt" starts there, Kelly Ke63 §5).
struct ReadingProgress: Codable, Equatable, Sendable {
    var sentence: Int
    var savedAt: Date
    /// D335 (Oscar 13 dec): the sentence's own words. A number alone pointed at another sentence after the text was
    /// changed above it. Nil in a place saved before this, and after the end.
    var text: String?

    /// Where to go on in the text as it is now (`sentences`, all of them in order). The saved sentence is looked
    /// for by its words: at its number, else the nearest one that says the same. Nil when it is not there any more
    /// (it was changed or removed), so the text begins from the beginning and never in the middle of something else.
    func place(in sentences: [String]) -> Int? {
        guard let text else { return sentences.indices.contains(sentence) ? sentence : nil }
        if sentences.indices.contains(sentence), sentences[sentence] == text { return sentence }
        return sentences.indices.filter { sentences[$0] == text }.min { abs($0 - sentence) < abs($1 - sentence) }
    }

    static let key = "earmind.reading.progress"

    static func load(_ drillID: UUID, _ defaults: UserDefaults) -> ReadingProgress? {
        all(defaults)[drillID.uuidString]
    }

    static func save(_ drillID: UUID, sentence: Int, text: String? = nil, _ defaults: UserDefaults, now: Date = Date()) {
        var all = all(defaults)
        all[drillID.uuidString] = ReadingProgress(sentence: sentence, savedAt: now, text: text)
        if all.count > 50 {
            // Only the 50 latest texts are remembered.
            for key in all.sorted(by: { $0.value.savedAt > $1.value.savedAt }).dropFirst(50).map(\.key) {
                all[key] = nil
            }
        }
        if let data = try? JSONEncoder().encode(all) { defaults.set(data, forKey: key) }
    }

    static func clear(_ drillID: UUID, _ defaults: UserDefaults) {
        var all = all(defaults)
        all[drillID.uuidString] = nil
        if let data = try? JSONEncoder().encode(all) { defaults.set(data, forKey: key) }
    }

    private static func all(_ defaults: UserDefaults) -> [String: ReadingProgress] {
        guard let data = defaults.data(forKey: key) else { return [:] }
        return (try? JSONDecoder().decode([String: ReadingProgress].self, from: data)) ?? [:]
    }
}

/// D185 (A105): the reading mode's player. A text is parts (headings and paragraphs) of sentences; each part is one
/// file. No microphone, only files and presses, like `RepetitionPlayer`.
///
/// The AirPods, Control Center, the Lock Screen and the screen's buttons all send the three events of D142, which
/// mean what they mean in an ordinary player (Play/Pause, Next track, Previous track):
/// - 1 press (`.long`): pause, and 1 press again goes on **from the start of the sentence** (D164);
/// - 2 presses (`.short`): the next sentence (the next part's first after a part's last);
/// - 3 presses (`.pauseToggle`): the previous sentence, never before the first.
///
/// While paused, 2 and 3 presses move the place and stay paused; the next 1 press reads from there. A tap on a sentence
/// reads from it, also when paused (Kelly Ke63 §3). After the last sentence the text stops (`atEnd`, Ke63 "Slut på
/// texten"): 1 press = Börja om, 3 presses = the last sentence, 2 presses nothing. Only `stop()` (Avsluta) ends it.
///
/// A part whose sound is not downloaded is waited for in silence (`waitingForAudio`); with A103 everything downloaded
/// plays without network.
@MainActor
@Observable
final class ReadingPlayer {
    enum Phase: Equatable, Sendable {
        case idle
        case reading
        /// The part's sound is not on the phone yet; looked for again every `audioRetrySeconds`.
        case waitingForAudio
        /// After the last sentence (Ke63 "Slut på texten").
        case atEnd
    }

    struct Position: Equatable, Sendable {
        var part: Int
        var sentence: Int
    }

    private(set) var phase: Phase = .idle
    private(set) var isPaused = false
    /// Why it paused: a press, or iOS (a call, Siri, an AirPod out). Only iOS's own pause comes back by itself.
    private(set) var pausedBySystem = false
    /// D366 (Fable): paused because the sound's way out went (iOS's `oldDeviceUnavailable`: AirPods gone, and
    /// possibly an AirPod out of the ear; untested on device which). Only for a pause iOS made for that reason; any
    /// other pause, Fortsätt, a jump or Avsluta makes it false. The sound itself does nothing new.
    var pausedForLostOutput: Bool { isPaused && pausedBySystem && lostOutput }
    private var lostOutput = false
    /// The sentence being read, or to start from, counted through the whole text (0-based): "Mening 5 av 9".
    private(set) var sentenceIndex: Int

    let parts: [ReadingParagraph]
    /// Part and sentence of every sentence number.
    let positions: [Position]
    /// A172: the text's stycken (`ReadingSections`).
    let sections: [ReadingSection]
    /// D335 (Kelly Ke111 §11; replaces A172's step by stycke, Ke98 §5): 2 presses = the next sentence and 3 = the
    /// one before, in every text and in a band's text clips (the step goes on over the clips' borders). A recording
    /// and a video's sound have no sentences. They are these parts: 2 presses go to the next clip, 3 to the clip's
    /// own beginning, and "igen" plays it again from the top.
    var wholeParts: Set<Int> = []
    /// Always false since D335. Still here only because Toby's E2E test for notes reads it; it goes when his test
    /// has been changed.
    var stepsBySection: Bool { false }
    /// D340 (3): 3 presses (and "igen") within this many seconds of a sentence's start go to the sentence before
    /// it; after that the sentence itself begins again, as back in Apple's players.
    static let previousWindow: TimeInterval = 3
    /// A172 ("Upprepa stycket"): this stycke is read again when it ends, until it is turned off or another is chosen.
    private(set) var repeatingSection: Int?
    /// A84 (D151): the chosen tempo, as for the questions (the voice never under 0.7). A172: a change is heard at
    /// once, in the file that plays.
    var tempo: Double = 1 {
        didSet {
            guard tempo != oldValue, !inPace else { return }
            current?.rate = voiceRate
            step("tempo \(String(format: "%.2f", tempo))")
        }
    }
    /// A136 (D220.1): "Skriv i takt": 0,85× and a pause after each phrase (`WritingPace`).
    var inPace = false
    /// Called when the sentence changes, with the sentence to come back to; 0 after the end (next time from the start).
    var onProgress: (@MainActor (Int) -> Void)?
    /// Every step as one line, for the log and the Simulator tests.
    var onStep: (@MainActor (String) -> Void)?
    /// A108 (D194): the text was read to its end.
    var onEnd: (@MainActor () -> Void)?
    /// Toby (T36 after K100): some sound of this text has started to play. Until then the text is only waited for:
    /// the time of a repetition does not run, and "Säg i AirPods" may still give up (D225).
    private(set) var hasSounded = false
    var onFirstSound: (@MainActor () -> Void)?

    static let audioRetrySeconds = 1.0

    private let audioAt: @MainActor (Int) -> ReadingAudio?
    private let source: any RepetitionAudioSource
    private let timer: any RepetitionTimer
    private var current: (any RepetitionAudioPlayer)?
    /// The part `current` plays, and its sentence times.
    private var currentPart: Int?
    private var currentAudio: ReadingAudio?
    /// A136: where `current` stops for a pause, when it is read in pace.
    private var plan: WritingPace.Plan?
    private var failuresInARow = 0
    /// A172: the length of each part's file, known once it has been opened (the Lock Screen's time).
    private var partDurations: [Int: TimeInterval] = [:]

    private var voiceRate: Float { Float(inPace ? WritingPace.rate : max(RepetitionPlayer.lowestVoiceRate, tempo)) }

    /// `audio` gives a part's file and times, or nil while it is not downloaded; asked each time a part begins.
    init(parts: [ReadingParagraph], audio: @escaping @MainActor (Int) -> ReadingAudio?,
         source: any RepetitionAudioSource, timer: any RepetitionTimer, startAt: Int = 0,
         sections: [ReadingSection]? = nil) {
        self.parts = parts
        self.positions = parts.enumerated().flatMap { p, part in
            part.sentences.indices.map { Position(part: p, sentence: $0) }
        }
        self.sections = sections ?? ReadingSections.make(parts)
        self.audioAt = audio
        self.source = source
        self.timer = timer
        self.sentenceIndex = positions.isEmpty ? 0 : min(max(startAt, 0), positions.count - 1)
    }

    var sentenceCount: Int { positions.count }
    var isRunning: Bool { phase != .idle }
    var isAtEnd: Bool { phase == .atEnd }

    /// The part being read.
    var position: Position? { positions.indices.contains(sentenceIndex) ? positions[sentenceIndex] : nil }

    var currentSentence: String? {
        guard let position else { return nil }
        return parts[position.part].sentences[position.sentence]
    }

    /// Ke63: the heading the reader is under ("Mening 5 av 9" and the heading; the Lock Screen's title). Nil before
    /// the first heading and in a text without headings.
    var currentHeading: String? {
        guard let position else { return nil }
        return parts[...position.part].last(where: \.isHeading)?.sentences.joined(separator: " ")
    }

    // MARK: Stycken (A172)

    /// The stycke being read (0-based).
    var sectionIndex: Int { sections.lastIndex { $0.firstSentence <= sentenceIndex } ?? 0 }
    var currentSection: ReadingSection? { sections.indices.contains(sectionIndex) ? sections[sectionIndex] : nil }

    /// A tap on a stycke in the list: reads from its start, also when paused. Another stycke ends "Upprepa stycket".
    func jump(toSection index: Int) {
        guard isRunning, sections.indices.contains(index) else { return }
        if repeatingSection != index { repeatingSection = nil }
        jump(to: sections[index].firstSentence)
    }

    /// A181: Siri's "Nästa klipp" is named after the clip, so it goes to the next clip (stycke) also where two presses
    /// go to the next sentence (D335). After the last clip the band ends or goes round, as after its last sentence.
    func nextSection() {
        guard isRunning, phase != .atEnd, !sections.isEmpty else { return }
        let target = sectionIndex + 1
        guard target < sections.count else {
            step("next clip after the last")
            reachEnd()
            return
        }
        repeatingSection = nil
        step("next clip → \(target + 1)")
        let sentence = sections[target].firstSentence
        if isPaused { place(at: sentence) } else { read(from: sentence) }
    }

    /// "Upprepa stycket": the stycke is read again each time it ends. Nil turns it off.
    func setRepeat(section index: Int?) {
        guard index.map({ sections.indices.contains($0) }) ?? true else { return }
        repeatingSection = index
        step(index.map { "repeat part \($0 + 1)" } ?? "repeat off")
    }

    /// Seconds into the stycke (a band's clip), by its files' own time (at the normal speed): the Lock Screen's time
    /// for a clip. Nil when no file of it is open.
    var sectionTime: (elapsed: TimeInterval, duration: TimeInterval)? {
        guard let current, let part = currentPart, let section = currentSection, section.parts.contains(part) else { return nil }
        let before = (section.parts.lowerBound..<part).reduce(0) { $0 + (partDurations[$1] ?? 0) }
        let known = section.parts.reduce(0) { $0 + (partDurations[$1] ?? 0) }
        return (before + current.currentTime, max(known, before + current.duration))
    }

    // MARK: Time left (D335, Kelly Ke111 §5)

    /// About how many seconds are left of the text, read once at the chosen tempo ("0:21 kvar"). The file that plays
    /// and the files that have been opened count with their own length. The rest is counted by its letters, at the
    /// pace of the files known so far (the voice's own), else `NoteParts.charsPerSecond`. An estimate: it is put
    /// right each time a new file is opened. Nil in pace (its pauses are not counted) and for an empty text.
    var secondsLeft: TimeInterval? {
        guard !inPace, let position else { return nil }
        if phase == .atEnd { return 0 }
        let pace = knownPace
        var left: TimeInterval
        if let current, let currentAudio, currentPart == position.part {
            // Paused, it goes on from the sentence's beginning (D164).
            let at = isPaused ? currentAudio.start(of: position.sentence) : current.currentTime
            left = max(0, current.duration - at)
        } else {
            left = Double(chars(ofPart: position.part, from: position.sentence)) / pace
        }
        for part in parts.indices where part > position.part { left += length(ofPart: part, pace: pace) }
        return left / Double(voiceRate)
    }

    /// Seconds into the whole text and its whole length, by the files' own time (at the normal speed): the Lock
    /// Screen's time for a text (Ke111 §5.8). Files that have not been opened are counted by their letters, as in
    /// `secondsLeft`. Nil when no file is open, and in pace.
    var wholeTime: (elapsed: TimeInterval, duration: TimeInterval)? {
        guard !inPace, let current, let part = currentPart, parts.indices.contains(part) else { return nil }
        let pace = knownPace
        let before = (0..<part).reduce(0.0) { $0 + length(ofPart: $1, pace: pace) }
        let after = parts.indices.reduce(0.0) { $1 > part ? $0 + length(ofPart: $1, pace: pace) : $0 }
        return (before + current.currentTime, before + current.duration + after)
    }

    /// Letters a second in the files that have been opened (the voice's own pace), else the usual.
    private var knownPace: Double {
        let known = partDurations.filter { parts.indices.contains($0.key) && $0.value > 0 }
        let knownChars = known.keys.reduce(0) { $0 + chars(ofPart: $1, from: 0) }
        let knownSeconds = known.values.reduce(0, +)
        return knownChars > 0 && knownSeconds > 0 ? Double(knownChars) / knownSeconds : NoteParts.charsPerSecond
    }

    private func length(ofPart part: Int, pace: Double) -> TimeInterval {
        partDurations[part] ?? Double(chars(ofPart: part, from: 0)) / pace
    }

    private func chars(ofPart part: Int, from sentence: Int) -> Int {
        parts[part].sentences.dropFirst(sentence).reduce(0) { $0 + $1.count }
    }

    func start() {
        guard !positions.isEmpty, phase == .idle else { return }
        step("start at sentence \(sentenceIndex + 1) of \(positions.count)")
        read(from: sentenceIndex)
    }

    /// Avsluta: the place is kept by `onProgress`.
    func stop() {
        timer.cancel()
        drop()
        phase = .idle
        isPaused = false
        pausedBySystem = false
        step("stop")
    }

    // MARK: Presses

    func handle(_ event: RepetitionEvent) {
        guard isRunning else { return }
        switch event {
        case .long: playPause()
        case .short: move(by: 1)
        case .pauseToggle: move(by: -1)
        }
    }

    /// Ke63 §3: a tap on a sentence reads from it, also when paused.
    func jump(to sentence: Int) {
        guard isRunning, positions.indices.contains(sentence) else { return }
        isPaused = false
        pausedBySystem = false
        step("tap on sentence \(sentence + 1)")
        read(from: sentence)
    }

    /// Ke63 "Börja om" on the end screen (the same as 1 press there).
    func startOver() {
        guard isRunning else { return }
        isPaused = false
        pausedBySystem = false
        step("from the beginning")
        read(from: 0)
    }

    private func playPause() {
        if phase == .atEnd { startOver(); return }
        if isPaused { resume(by: "press") } else { pause(bySystem: false) }
    }

    private func move(by delta: Int) {
        // A recording or a video's sound: 3 presses go to its own beginning (Kelly Ke111 §11).
        if delta < 0, phase != .atEnd, let position, wholeParts.contains(position.part) {
            step("previous → the beginning of the clip")
            if isPaused { place(at: sentenceIndex) } else { read(from: sentenceIndex) }
            return
        }
        // D340 (3), as back in Apple's players: a sentence that has been heard for more than `previousWindow` begins
        // again; within that time 3 presses go to the sentence before.
        if delta < 0, phase != .atEnd, heardOfSentence > Self.previousWindow {
            step("previous → the beginning of sentence \(sentenceIndex + 1)")
            if isPaused { place(at: sentenceIndex) } else { read(from: sentenceIndex) }
            return
        }
        let target = sentenceIndex + delta
        if phase == .atEnd {
            // 2 presses at the end do nothing; 3 presses read the last sentence again.
            guard delta < 0 else { return }
            step("previous from the end")
            read(from: positions.count - 1)
            return
        }
        if target >= positions.count {
            step("next after the last sentence")
            reachEnd()
            return
        }
        let clamped = max(target, 0)
        endRepeat(unlessIn: clamped)
        step("\(delta > 0 ? "next" : "previous") → sentence \(clamped + 1)")
        if isPaused {
            // Stays paused: the next 1 press reads from here.
            place(at: clamped)
        } else {
            read(from: clamped)
        }
    }

    /// Seconds heard of the sentence that is read: the file's own time since the sentence began, at the speed it
    /// plays. 0 when no file of it is open (its sound is waited for, or the place was moved while paused).
    private var heardOfSentence: TimeInterval {
        guard let position, let current, let audio = currentAudio, currentPart == position.part else { return 0 }
        return max(0, current.currentTime - audio.start(of: position.sentence)) / Double(voiceRate)
    }

    /// "Upprepa stycket" ends when a press leaves the stycke (as when another stycke is chosen in the list).
    private func endRepeat(unlessIn sentence: Int) {
        guard let repeating = repeatingSection, sections.indices.contains(repeating) else { return }
        let section = sections[repeating]
        if sentence < section.firstSentence || sentence >= section.firstSentence + section.sentenceCount { repeatingSection = nil }
    }

    /// The own command "igen" (A179; Kelly Ke111 §11): the sentence that was just read is read again. Within the
    /// first seconds of a sentence that is the one before it, later the sentence itself (as 3 presses, D340). A recording or a video's
    /// sound is played again from its beginning. At the end: the last sentence.
    func readAgain() {
        guard isRunning, !positions.isEmpty else { return }
        var target = min(max(sentenceIndex, 0), positions.count - 1)
        if phase == .atEnd {
            target = positions.count - 1
        } else if let position, !wholeParts.contains(position.part), target > 0, heardOfSentence <= Self.previousWindow {
            target -= 1
        }
        isPaused = false
        pausedBySystem = false
        step("again → sentence \(target + 1)")
        read(from: target)
    }

    // MARK: iOS

    /// A call, Siri, an alarm, an AirPod out of the ear or AirPods gone: pause, never end.
    func systemPaused(_ why: String, lostOutput: Bool = false) {
        guard isRunning, !isPaused, phase != .atEnd else { return }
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

    /// D340 (1): the sound that is waited for cannot be made at all (said in the ear by the phone's voice). Paused
    /// with the place kept, so nothing plays silence without end; the next 1 press looks for the sound again.
    func pauseForNoSound() {
        guard isRunning, !isPaused, phase == .waitingForAudio else { return }
        step("no sound can be made")
        pause(bySystem: true)
    }

    /// A172: iOS's sound services were reset: the open file cannot go on. Paused as by iOS, the place kept; the
    /// next 1 press opens the file again and reads from the sentence.
    func systemLostSound() {
        guard isRunning, phase != .atEnd else { return }
        if !isPaused { pause(bySystem: true) }
        drop()
        step("sound services reset: the file is opened again at the next press")
    }

    /// An interruption ended with `shouldResume`: only a pause iOS made comes back by itself.
    func systemResumed(_ why: String) {
        guard isRunning, isPaused, pausedBySystem else { return }
        resume(by: "system: \(why)")
    }

    // MARK: Following the sound

    /// Moves `sentenceIndex` to the sentence the sound is in. The session calls it a few times a second while reading
    /// (the highlighted sentence, the Lock Screen, the saved place).
    func followSound() {
        guard phase == .reading, !isPaused, let current, let part = currentPart, let audio = currentAudio else { return }
        let time = current.currentTime
        // Only sentences with a time of their own: without times the place stays where the presses put it.
        let known = min(parts[part].sentences.count, audio.times.count)
        guard known > 0, let inPart = (0..<known).last(where: { audio.start(of: $0) <= time + 0.01 }) else { return }
        let found = firstSentence(of: part) + inPart
        if found != sentenceIndex { setSentence(found) }
    }

    /// D335 (a fast start): the sound the reader stands and waits for may have come. The session asks a few times a
    /// second, so the text begins within a quarter of a second of its file instead of at the next whole second.
    func lookForSound() {
        guard phase == .waitingForAudio, !isPaused, let position, audioAt(position.part) != nil else { return }
        read(from: sentenceIndex)
    }

    // MARK: Steps

    private func firstSentence(of part: Int) -> Int {
        positions.firstIndex { $0.part == part } ?? 0
    }

    private func setSentence(_ i: Int) {
        sentenceIndex = i
        onProgress?(i)
    }

    private func drop() {
        current?.stop()
        current = nil
        currentPart = nil
        currentAudio = nil
        plan = nil
    }

    /// A136: plays on from where the file is: to its end, or in pace to the next phrase's end and a pause there.
    private func go() {
        guard let current, let part = currentPart else { return }
        let end = current.duration > 0 ? current.duration - 0.1 : .infinity
        if inPace, let stop = plan?.stops.first(where: { $0.time > current.currentTime + 0.05 && $0.time < end }) {
            current.onFinish = { [weak self] in self?.phraseEnded(part, stop) }
            current.play(until: stop.time)
        } else {
            current.onFinish = { [weak self] in self?.partEnded(part) }
            current.play(until: nil)
        }
    }

    /// A136: a phrase was said. The sound waits (the file stays where it is), then goes on with the next phrase.
    private func phraseEnded(_ part: Int, _ stop: WritingPace.Stop) {
        guard phase == .reading, currentPart == part, !isPaused else { return }
        let seconds = WritingPace.pause(words: stop.words)
        step("pace: \(stop.words) words, pause \(String(format: "%.1f", seconds)) s")
        timer.start(seconds: seconds) { [weak self] in
            guard let self, self.phase == .reading, !self.isPaused, self.currentPart == part else { return }
            self.go()
        }
    }

    /// Moves the place without sound (while paused).
    private func place(at i: Int) {
        timer.cancel()
        drop()
        if phase != .reading { phase = .reading }
        setSentence(i)
    }

    private func read(from i: Int) {
        timer.cancel()
        let position = positions[i]
        setSentence(i)
        if currentPart == position.part, let current, let audio = currentAudio {
            // The same file: only move in it.
            phase = .reading
            current.seek(to: audio.start(of: position.sentence))
            go()
            return
        }
        drop()
        guard let audio = audioAt(position.part) else {
            if phase != .waitingForAudio { step("waiting for the sound of part \(position.part + 1)") }
            phase = .waitingForAudio
            timer.start(seconds: Self.audioRetrySeconds) { [weak self] in
                guard let self, self.phase == .waitingForAudio, !self.isPaused, self.sentenceIndex == i else { return }
                self.read(from: i)
            }
            return
        }
        phase = .reading
        do {
            let player = try source.player(for: audio.url)
            failuresInARow = 0
            player.rate = voiceRate
            let part = position.part
            partDurations[part] = player.duration
            current = player
            currentPart = part
            currentAudio = audio
            plan = inPace ? WritingPace.plan(words: audio.words, sentences: audio.times,
                                             sentenceWords: parts[part].sentences.map { $0.split(whereSeparator: \.isWhitespace).count })
                : nil
            let start = audio.start(of: position.sentence)
            if start > 0 { player.seek(to: start) }
            go()
            if !hasSounded {
                hasSounded = true
                onFirstSound?()
            }
        } catch {
            failuresInARow += 1
            step("could not open \(audio.url.lastPathComponent): \(error.localizedDescription)")
            // The part is skipped after a second; a whole text that will not open waits longer instead of spinning.
            let wait: Double = failuresInARow < max(parts.count, 1) ? 1 : 30
            timer.start(seconds: wait) { [weak self] in
                guard let self, self.phase == .reading, !self.isPaused, self.current == nil else { return }
                if wait > 1 { self.failuresInARow = 0 }
                self.afterPart(position.part)
            }
        }
    }

    private func partEnded(_ part: Int) {
        guard phase == .reading, currentPart == part else { return }
        let tail = plan?.tailWords
        current = nil
        currentPart = nil
        currentAudio = nil
        plan = nil
        if inPace, let tail, tail > 0 {
            // A136: the last phrase of the part gets its pause too, before the next part (or the next lap).
            let seconds = WritingPace.pause(words: tail)
            step("pace: \(tail) words, pause \(String(format: "%.1f", seconds)) s")
            timer.start(seconds: seconds) { [weak self] in
                guard let self, self.phase == .reading, !self.isPaused, self.current == nil else { return }
                self.afterPart(part)
            }
            return
        }
        afterPart(part)
    }

    private func afterPart(_ part: Int) {
        // A172 ("Upprepa stycket"): the stycke that just ended is read again.
        if let repeating = repeatingSection, sections.indices.contains(repeating), sections[repeating].parts.upperBound == part {
            step("part \(repeating + 1) again")
            read(from: sections[repeating].firstSentence)
            return
        }
        guard let next = positions.firstIndex(where: { $0.part > part }) else {
            reachEnd()
            return
        }
        read(from: next)
    }

    private func reachEnd() {
        timer.cancel()
        drop()
        phase = .atEnd
        isPaused = false
        pausedBySystem = false
        step("end of the text")
        onEnd?()
        // The next start begins from the beginning (Ke63: the text does not go round by itself).
        onProgress?(0)
    }

    private func pause(bySystem: Bool) {
        isPaused = true
        pausedBySystem = bySystem
        lostOutput = false
        timer.cancel()
        current?.pause()
        step(bySystem ? "paused by iOS" : "paused")
    }

    private func resume(by why: String) {
        let byUser = !pausedBySystem
        isPaused = false
        pausedBySystem = false
        step("go on (\(why))")
        guard phase == .reading, let current else {
            read(from: sentenceIndex)
            return
        }
        if byUser, let position, let audio = currentAudio {
            // D164: the user's pause goes on from the start of the sentence; iOS's own short pause from the word.
            current.seek(to: audio.start(of: position.sentence))
        }
        go()
    }

    private func step(_ line: String) {
        Log.repetition.info("Reading: \(line, privacy: .public)")
        onStep?(line)
    }
}

#if DEBUG
extension ReadingPlayer {
    /// The Simulator screenshots (A106): the player in a given state, without sound or timers.
    func stageForScreenshot(_ phase: Phase, sentence: Int, paused: Bool = false) {
        self.phase = phase
        self.sentenceIndex = min(max(sentence, 0), max(positions.count - 1, 0))
        self.isPaused = paused
    }
}
#endif
