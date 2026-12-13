import Foundation
import Testing
@testable import Lumen

/// D335 (Kelly Ke111 §5): what the one player for all reading aloud needs from the core: about how long is left of a
/// text that is read once ("0:21 kvar"), and whether any text is read aloud (so the player is only hidden while Start
/// shows what plays). Pretend players; no sound, no server, no model, 0 ElevenLabs (D180, D323).
@MainActor
@Suite struct D335PlayerCoreTests {
    typealias MockSource = A78RepetitionTests.MockSource
    typealias MockTimer = A78RepetitionTests.MockTimer

    private func chars(_ parts: [ReadingParagraph]) -> Int {
        parts.reduce(0) { $0 + $1.sentences.reduce(0) { $0 + $1.count } }
    }

    private func close(_ a: TimeInterval?, _ b: TimeInterval) -> Bool {
        guard let a else { return false }
        return abs(a - b) < 0.001
    }

    /// Before any file has been opened, the time is counted by the letters.
    @Test func withoutSoundTheTimeIsCountedByTheLetters() {
        let parts = A172Notes.drill.readingParts
        let reader = ReadingPlayer(parts: parts, audio: { _ in nil }, source: MockSource(), timer: MockTimer())
        reader.start()
        #expect(reader.phase == .waitingForAudio)
        #expect(close(reader.secondsLeft, Double(chars(parts)) / NoteParts.charsPerSecond))
    }

    /// The file that plays counts with its own length, and the rest at the pace of the files known so far.
    @Test func theFileThatPlaysCountsWithItsOwnLength() throws {
        let parts = A172Notes.drill.readingParts
        let source = MockSource()
        let reader = ReadingPlayer(parts: parts, audio: { A172Notes.audio($0) }, source: source, timer: MockTimer())
        reader.start()
        let first = try #require(source.made.first)
        first.advance(1) // the pretend file is 4 s long
        let pace = Double(chars([parts[0]])) / 4 // the voice's own pace, by the one file known
        let rest = Double(chars(Array(parts.dropFirst()))) / pace
        #expect(close(reader.secondsLeft, 3 + rest))
    }

    @Test func aFasterTempoLeavesLessTime() throws {
        let parts = A172Notes.drill.readingParts
        let source = MockSource()
        let reader = ReadingPlayer(parts: parts, audio: { A172Notes.audio($0) }, source: source, timer: MockTimer())
        reader.start()
        let once = try #require(reader.secondsLeft)
        reader.tempo = 2
        #expect(close(reader.secondsLeft, once / 2))
    }

    /// "Skriv i takt" stops after every phrase; those pauses are not counted, so nothing is said.
    @Test func inPaceNothingIsSaid() {
        let reader = ReadingPlayer(parts: A172Notes.drill.readingParts, audio: { A172Notes.audio($0) },
                                   source: MockSource(), timer: MockTimer())
        reader.inPace = true
        reader.start()
        #expect(reader.secondsLeft == nil)
    }

    @Test func anEmptyTextHasNoTimeLeftToSay() {
        let reader = ReadingPlayer(parts: [], audio: { _ in nil }, source: MockSource(), timer: MockTimer())
        #expect(reader.secondsLeft == nil)
    }

    /// The session gives the reader's time, and nothing when no text is read.
    @Test func theSessionGivesTheTimeOfTheTextThatIsRead() throws {
        let source = MockSource()
        let session = A172Notes.session(source)
        #expect(session.readingSecondsLeft == nil)
        session.startReading(A172Notes.drill, saying: .init(repeatMinutes: nil)) { A172Notes.audio($0) }
        let left = try #require(session.readingSecondsLeft)
        #expect(left > 0)
        session.stop()
        #expect(session.readingSecondsLeft == nil)
    }

    // MARK: "Igen" and whole clips (Kelly Ke111 §11)

    /// "Igen" is heard a moment after the sentence it is about has ended: early in a sentence it means the one
    /// before, later the sentence itself.
    @Test func igenReadsTheSentenceThatWasJustRead() throws {
        let source = MockSource()
        let reader = ReadingPlayer(parts: A172Notes.drill.readingParts, audio: { A172Notes.audio($0) },
                                   source: source, timer: MockTimer())
        reader.start()
        reader.handle(.short)
        reader.handle(.short) // the paragraph's second sentence, which begins 2 s into its file
        let file = try #require(source.made.last)
        #expect(reader.sentenceIndex == 2 && file.currentTime == 2)
        file.advance(1)
        reader.readAgain()
        #expect(reader.sentenceIndex == 1 && file.currentTime == 0 && file.isPlaying, "1 s in: the sentence before")
        file.advance(3.5)
        reader.readAgain()
        #expect(reader.sentenceIndex == 1 && file.currentTime == 0, "well into it: the sentence itself")
        #expect(source.made.count == 2, "the same file all along")
    }

    /// A recording or a video's sound has no sentences: "igen" and 3 presses play it from its beginning, and never
    /// go to what was before it.
    @Test func aWholeClipIsPlayedAgainFromItsBeginning() throws {
        let source = MockSource()
        let reader = ReadingPlayer(parts: A172Notes.drill.readingParts, audio: { A172Notes.audio($0) },
                                   source: source, timer: MockTimer())
        reader.wholeParts = [2]
        reader.start()
        reader.jump(to: 3) // the third part
        let file = try #require(source.made.last)
        file.advance(1)
        reader.readAgain()
        #expect(reader.sentenceIndex == 3 && file.currentTime == 0 && file.isPlaying)
        file.advance(1)
        reader.handle(.pauseToggle) // 3 presses
        #expect(reader.sentenceIndex == 3 && file.currentTime == 0 && source.made.last === file)
        reader.handle(.short) // 2 presses: on to the next
        #expect(reader.sentenceIndex == 4)
    }

    /// A text from Läs upp texten (not from Säg i AirPods) is read aloud too: the one player can be hidden for it
    /// while Start shows what plays, and the sound goes on.
    @Test func aTextThatIsReadAloudIsKnownWhateverItsKind() async throws {
        let folder = try A79A81RepetitionTests.folder("d335-player")
        let store = DrillStore(url: folder.appendingPathComponent("drills.json"))
        let defaults = try #require(UserDefaults(suiteName: "d335p-\(UUID().uuidString)"))
        let session = RepetitionSession(inputs: [], makeSource: { MockSource() }, makeTimer: { MockTimer() }, defaults: defaults,
                                        activatesAudioSession: false)
        let model = RepetitionModel(store: store, session: session, maker: MockDrillMaker(), audio: D335ReadAloudTests.WaitingAudio(),
                                    sharing: DrillShareClient(cloud: nil), remote: RemoteCommandHub(), cloud: nil,
                                    defaults: defaults)
        let drill = A172Notes.drill // an exam of the kind text, not said
        store.save(drill)
        #expect(!model.isReadingAloud)
        await model.read(drill, waitingForSound: true)
        #expect(model.isReadingAloud && !model.isSayingOnCard && model.showsPlayer)
        model.showsPlayer = false // the player is hidden
        #expect(model.isReadingAloud && session.isActive, "the text goes on")
        model.end()
        #expect(!model.isReadingAloud)
    }
}
