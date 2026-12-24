import AVFAudio
import Foundation
import Testing
@testable import Lumen

/// A172 (D276, Kelly Ke98 §5–§7): listening to one's notes in "Säg i AirPods" with the screen locked. Stycken, the
/// presses and the Lock Screen's buttons, Now Playing, calls and other interruptions, going on where one stopped
/// (also after the app was closed), the speed and "Upprepa stycket". Mock players and hand-fired timers; no sound,
/// 0 ElevenLabs (D180). That it really goes on with the screen locked is for the phone (D209).
@MainActor
@Suite struct A172Tests {
    typealias MockSource = A78RepetitionTests.MockSource
    typealias MockTimer = A78RepetitionTests.MockTimer

    private func start(_ source: MockSource, minutes: Int? = nil, at sentence: Int = 0,
                       defaults: UserDefaults? = nil) throws -> (RepetitionSession, ReadingPlayer) {
        let session = A172Notes.session(source, defaults: defaults)
        session.startReading(A172Notes.drill, at: sentence, saying: .init(repeatMinutes: minutes)) { A172Notes.audio($0) }
        return (session, try #require(session.reader))
    }

    // MARK: Stycken

    @Test func aHeadingBelongsToTheParagraphAfterIt() {
        let sections = ReadingSections.make(A172Notes.drill.readingParts)
        #expect(sections.map(\.parts) == [0...1, 2...2, 3...4])
        #expect(sections.map(\.firstSentence) == [0, 3, 4])
        #expect(sections.map(\.sentenceCount) == [3, 1, 2])
        #expect(sections.map(\.title) == ["Fotosyntes", "Cellandningen bryter ner sockret och…", "Kolets kretslopp"])
        #expect(sections.map(\.hasHeading) == [true, false, true])
    }

    @Test func theTitleIsTheFirstWordsCutAtAWord() {
        #expect(ReadingSections.title("Kort rad.") == "Kort rad.")
        let long = ReadingSections.title("Mitokondrierna är cellens kraftverk och där sker cellandningen.")
        #expect(long.count <= ReadingSections.titleLimit + 1 && long.hasSuffix("…"))
        #expect(!long.dropLast().hasSuffix(" "))
        #expect(ReadingSections.make([ReadingParagraph(sentences: [])]).isEmpty, "a part without a sentence is no stycke")
    }

    // MARK: Presses: 2 = the next sentence, 3 = the one before (D335, Kelly Ke111 §11; before: by stycke)

    @Test func twoPressesStepThroughTheSentencesToTheEnd() throws {
        let source = MockSource()
        let (session, reader) = try start(source)
        #expect(reader.sentenceIndex == 0 && reader.sentenceCount == 6)
        session.press(.short)
        #expect(reader.sentenceIndex == 1 && source.last.url.lastPathComponent == "n1.mp3")
        session.press(.short)
        #expect(reader.sentenceIndex == 2 && source.last.url.lastPathComponent == "n1.mp3" && source.last.currentTime == 2,
                "the next sentence, in the same file")
        for _ in 0..<3 { session.press(.short) }
        #expect(reader.sentenceIndex == 5 && reader.sectionIndex == 2 && !reader.isAtEnd)
        session.press(.short)
        #expect(reader.isAtEnd, "after the last sentence the text ends (it is read once)")
    }

    @Test func theReadingModeStillStepsBySentence() throws {
        // A text from Nytt prov (not "Säg i AirPods") keeps Ke63's presses: 2 = the next sentence.
        let source = MockSource()
        let session = A172Notes.session(source)
        session.startReading(A172Notes.drill) { A172Notes.audio($0) }
        let reader = try #require(session.reader)
        session.press(.short)
        #expect(reader.sentenceIndex == 1)
    }

    @Test func threePressesGoToTheSentenceBefore() throws {
        let source = MockSource()
        let (session, reader) = try start(source)
        session.press(.short)
        session.press(.short) // the paragraph's second sentence
        let file = source.last
        file.advance(1.5)
        session.press(.pauseToggle)
        #expect(reader.sentenceIndex == 1 && source.last === file && file.currentTime == 0 && file.isPlaying,
                "the sentence before, in the same file")
        session.press(.pauseToggle)
        #expect(reader.sentenceIndex == 0 && source.last.url.lastPathComponent == "n0.mp3", "and the one before that: the heading")
        session.press(.pauseToggle)
        #expect(reader.sentenceIndex == 0, "at the first sentence it stays")
    }

    @Test func threePressesInAStyckesSecondFileGoToItsHeading() throws {
        let source = MockSource()
        let (session, reader) = try start(source)
        source.last.finish() // the heading is read; the paragraph begins
        #expect(source.last.url.lastPathComponent == "n1.mp3" && reader.sectionIndex == 0)
        source.last.advance(0.5)
        session.press(.pauseToggle)
        #expect(reader.sectionIndex == 0 && reader.sentenceIndex == 0, "4 s of heading are behind: its own beginning")
        #expect(source.last.url.lastPathComponent == "n0.mp3")
    }

    @Test func whilePausedThePressesMoveThePlaceAndStayPaused() throws {
        let source = MockSource()
        let (session, reader) = try start(source)
        session.press(.long)
        #expect(reader.isPaused)
        session.press(.short)
        session.press(.short)
        #expect(reader.isPaused && reader.sentenceIndex == 2)
        let made = source.made.count
        session.press(.long)
        #expect(!reader.isPaused && source.made.count == made + 1 && source.last.url.lastPathComponent == "n1.mp3")
        #expect(source.last.currentTime == 2, "from the sentence the presses came to")
    }

    @Test func aTapOnAStyckeReadsFromItsStart() throws {
        let source = MockSource()
        let (session, reader) = try start(source)
        session.read(fromSection: 2)
        #expect(reader.sectionIndex == 2 && reader.sentenceIndex == 4)
        session.read(fromSection: 9)
        #expect(reader.sectionIndex == 2, "a stycke that is not there changes nothing")
    }

    @Test func aStyckeWhoseSoundIsNotHereIsWaitedFor() throws {
        final class Sounds { var here: Set<Int> = [0, 1] }
        let sounds = Sounds()
        let source = MockSource()
        let timer = MockTimer()
        let session = RepetitionSession(inputs: [], makeSource: { source }, makeTimer: { timer },
                                        defaults: UserDefaults(suiteName: "a172-\(UUID().uuidString)")!, activatesAudioSession: false)
        session.startReading(A172Notes.drill, saying: .init(repeatMinutes: nil)) { sounds.here.contains($0) ? A172Notes.audio($0) : nil }
        let reader = try #require(session.reader)
        session.read(fromSection: 1) // a tap on the second stycke
        #expect(reader.phase == .waitingForAudio && timer.pending != nil, "the timer (which plays silence on the phone) keeps it alive")
        sounds.here.insert(2)
        timer.fire()
        #expect(reader.phase == .reading && source.last.url.lastPathComponent == "n2.mp3")
    }

    // MARK: Upprepa stycket

    @Test func aRepeatedStyckeIsReadAgainUntilAnotherIsChosen() throws {
        let source = MockSource()
        let (session, reader) = try start(source)
        session.setRepeat(section: 0)
        #expect(reader.repeatingSection == 0)
        source.last.finish() // heading
        source.last.finish() // paragraph: the stycke ended
        #expect(source.last.url.lastPathComponent == "n0.mp3" && reader.sectionIndex == 0, "again from its heading")
        source.last.finish()
        source.last.finish()
        #expect(source.last.url.lastPathComponent == "n0.mp3", "and again")

        session.read(fromSection: 1) // another stycke ends the repeat
        #expect(reader.repeatingSection == nil && reader.sectionIndex == 1)
        source.last.finish()
        #expect(reader.sectionIndex == 2, "it goes on as usual")
    }

    /// D335: the presses step by sentence. Inside the stycke the repeat stays; a press out of it ends it.
    @Test func aPressOutOfARepeatedStyckeEndsTheRepeat() throws {
        let source = MockSource()
        let (session, reader) = try start(source)
        session.setRepeat(section: 0)
        session.press(.short)
        session.press(.short)
        #expect(reader.repeatingSection == 0 && reader.sentenceIndex == 2, "still in the stycke")
        session.press(.short)
        #expect(reader.repeatingSection == nil && reader.sectionIndex == 1)
    }

    @Test func repeatCanBeTurnedOff() throws {
        let source = MockSource()
        let (session, reader) = try start(source)
        session.read(fromSection: 1)
        session.setRepeat(section: 1)
        source.last.finish()
        #expect(reader.sectionIndex == 1)
        session.setRepeat(section: nil)
        source.last.finish()
        #expect(reader.sectionIndex == 2)
        session.setRepeat(section: 7)
        #expect(reader.repeatingSection == nil, "a stycke that is not there is not repeated")
    }

    // MARK: The speed

    @Test func theSpeedChangesAtOnceAndStays() throws {
        let source = MockSource()
        let (session, reader) = try start(source)
        session.setTempo(1.5)
        #expect(source.last.rate == 1.5 && reader.tempo == 1.5)
        session.press(.short)
        #expect(source.last.rate == 1.5, "the next stycke too")
        session.setTempo(0.5)
        #expect(source.last.rate == Float(RepetitionPlayer.lowestVoiceRate), "the voice is never slower than its lowest")
    }

    // MARK: Now Playing (Ke98 §6)

    /// D335 (Kelly Ke111 §5.8 and §11): the text's name, the sentence and the whole text's time. Never "Stycke".
    @Test func theLockScreenSaysTheSentenceAndTheWholeTextsTime() throws {
        let source = MockSource()
        let (session, reader) = try start(source)
        var shown = RepetitionSession.sayingNowPlaying(reader, notes: "Biologi kap. 3")
        #expect(shown.title == "Biologi kap. 3")
        #expect(shown.artist == "EarMind · Mening 1 av 6")
        #expect(shown.album == "Biologi kap. 3")
        #expect(shown.rate == 1 && shown.elapsed == 0)

        source.last.finish() // the heading (4 s); the paragraph plays
        source.last.advance(1.5)
        shown = RepetitionSession.sayingNowPlaying(reader, notes: "Biologi kap. 3")
        #expect(shown.title == "Biologi kap. 3" && shown.artist == "EarMind · Mening 2 av 6")
        #expect(shown.elapsed == 5.5, "the time into the whole text: the heading and 1.5 s of the paragraph")
        #expect((shown.duration ?? 0) > 8, "the two files that are known, and the rest counted by its letters")

        reader.jump(to: 3) // a tap on the fourth sentence: the third file
        shown = RepetitionSession.sayingNowPlaying(reader, notes: "Biologi kap. 3")
        #expect(shown.title == "Biologi kap. 3" && shown.artist == "EarMind · Mening 4 av 6")
        #expect(shown.elapsed == 8 && (shown.duration ?? 0) > 12)

        session.setTempo(1.25)
        #expect(RepetitionSession.sayingNowPlaying(reader, notes: "x").rate == 1.25, "the clock runs as the sound does")
        session.press(.long)
        #expect(RepetitionSession.sayingNowPlaying(reader, notes: "x").rate == 0, "paused")
    }

    // MARK: The Lock Screen's buttons and the AirPods (remote commands)

    @Test func nextAndPreviousOnTheLockScreenStepBySentence() async throws {
        let source = MockSource()
        let hub = RemoteCommandHub()
        let session = A172Notes.session(source, inputs: [AirPodsRepetitionInput(hub: hub)])
        session.startReading(A172Notes.drill, saying: .init(repeatMinutes: nil)) { A172Notes.audio($0) }
        let reader = try #require(session.reader)
        await hub.route(.next)
        #expect(reader.sentenceIndex == 1)
        await hub.route(.previous)
        #expect(reader.sentenceIndex == 0)
        await hub.route(.toggle)
        #expect(reader.isPaused)
        await hub.route(.toggle)
        #expect(!reader.isPaused)
        session.stop()
        #expect(!hub.isTakenOver)
    }

    @Test func aQuizStillTakesEveryCommandAsAPress() {
        // D142: in Starta prov, play, pause and toggle are all "1 press" (the long answer). A172 changes texts only.
        let source = MockSource()
        let input = AirPodsRepetitionInput(hub: RemoteCommandHub())
        let session = A172Notes.session(source, inputs: [input])
        session.start(A79A81RepetitionTests.bio(2), tracks: A78RepetitionTests.tracks(2))
        #expect(input.onCommand == nil, "a quiz gets the presses as events, as before")
        session.startReading(A172Notes.drill, saying: .init(repeatMinutes: nil)) { A172Notes.audio($0) }
        #expect(input.onCommand != nil)
        session.stop()
        #expect(input.onCommand == nil)
    }

    // MARK: Calls and other interruptions

    private let began = AVAudioSession.InterruptionType.began.rawValue
    private let ended = AVAudioSession.InterruptionType.ended.rawValue
    private let shouldResume = AVAudioSession.InterruptionOptions.shouldResume.rawValue

    @Test func aCallPausesAndItGoesOnByItselfOnlyWhenIOSSaysSo() throws {
        let source = MockSource()
        let (session, reader) = try start(source)
        source.last.advance(1.2)
        session.interruption(typeRaw: began, optionsRaw: 0)
        #expect(reader.isPaused && reader.pausedBySystem && !source.last.isPlaying)
        session.interruption(typeRaw: ended, optionsRaw: shouldResume)
        #expect(!reader.isPaused && source.last.isPlaying)
        #expect(source.last.currentTime == 1.2, "from the word, not from the sentence's start (iOS's own pause)")
    }

    @Test func withoutShouldResumeItWaitsForAPressAndAsksForTheSoundAgain() throws {
        let source = MockSource()
        let (session, reader) = try start(source)
        session.interruption(typeRaw: began, optionsRaw: 0)
        session.interruption(typeRaw: ended, optionsRaw: 0)
        #expect(reader.isPaused, "a long call: it stays paused")
        #expect(session.reactivations == 0)
        session.press(.long)
        #expect(!reader.isPaused && source.last.isPlaying)
        #expect(session.reactivations == 1, "the audio session is asked for again before it plays")
    }

    @Test func myOwnPauseIsNotUndoneWhenACallEnds() throws {
        let source = MockSource()
        let (session, reader) = try start(source)
        session.press(.long)
        session.interruption(typeRaw: began, optionsRaw: 0)
        session.interruption(typeRaw: ended, optionsRaw: shouldResume)
        #expect(reader.isPaused, "only a pause iOS made comes back by itself")
        session.press(.long)
        #expect(session.reactivations == 0, "my own pause never lost the audio session")
    }

    @Test func airPodsOutPausesAndAPressGoesOn() throws {
        let source = MockSource()
        let (session, reader) = try start(source)
        session.routeChanged(reasonRaw: AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue)
        #expect(reader.isPaused && reader.pausedBySystem)
        #expect(reader.pausedForLostOutput, "D366: the screen can say the AirPods went")
        session.routeChanged(reasonRaw: AVAudioSession.RouteChangeReason.newDeviceAvailable.rawValue)
        #expect(reader.isPaused, "AirPods back in do not start it by themselves (as music does not)")
        #expect(reader.pausedForLostOutput, "still said until Fortsätt")
        session.press(.long)
        #expect(!reader.isPaused && session.reactivations == 1)
        #expect(!reader.pausedForLostOutput, "D366: gone again at Fortsätt")
        session.interruption(typeRaw: began, optionsRaw: 0)
        #expect(reader.isPaused && !reader.pausedForLostOutput, "a call is not lost AirPods")
    }

    // MARK: Going on where one stopped (Ke98 §7)

    @Test func thePlaceIsThereAfterTheAppWasClosed() throws {
        let suite = "a172-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let drill = A172Notes.drill
        do {
            let source = MockSource()
            let session = A172Notes.session(source, defaults: defaults)
            session.startReading(drill, saying: .init(repeatMinutes: 10)) { A172Notes.audio($0) }
            for _ in 0..<4 { session.press(.short) } // four sentences on (D335: the presses step by sentence)
            // In stycke 3; the app is killed here: no stop(), nothing more is saved
        }
        // The app starts again: a new session, the same UserDefaults.
        let again = A172Notes.session(MockSource(), defaults: UserDefaults(suiteName: suite))
        let point = try #require(again.resumePoint(for: drill))
        #expect(point.section == 2 && point.sectionCount == 3 && point.sentence == 4 && point.sentenceCount == 6, "Mening 5 av 6")
        #expect(again.lastResumable(among: [drill])?.drill.id == drill.id)

        again.startReading(drill, at: point.sentence, saying: .init(repeatMinutes: 10)) { A172Notes.audio($0) }
        #expect(again.reader?.sectionIndex == 2)
    }

    /// D335: the place is the sentence, also in the first stycke (before: the stycke's start, and never the first).
    @Test func aTextLeftInTheMiddleOfAStyckeGoesOnFromThatSentence() throws {
        let defaults = try #require(UserDefaults(suiteName: "a172-\(UUID().uuidString)"))
        let drill = A172Notes.drill
        let source = MockSource()
        let session = A172Notes.session(source, defaults: defaults)
        session.startReading(drill, saying: .init(repeatMinutes: nil)) { A172Notes.audio($0) }
        #expect(session.resumePoint(for: drill) == nil, "in the first sentence there is nothing to go on from")
        source.last.finish()       // the heading
        source.last.advance(2.5)   // the paragraph's second sentence
        session.reader?.followSound()
        let first = try #require(session.resumePoint(for: drill))
        #expect(first.section == 0 && first.sentence == 2, "still the first stycke, at its third sentence")
        session.press(.short)
        session.press(.short)
        session.stop()
        #expect(session.resumePoint(for: drill)?.section == 2)
    }

    @Test func aTextReadToItsEndStartsFromTheBeginning() throws {
        let defaults = try #require(UserDefaults(suiteName: "a172-\(UUID().uuidString)"))
        let drill = A172Notes.drill
        let source = MockSource()
        let session = A172Notes.session(source, defaults: defaults)
        session.startReading(drill, saying: .init(repeatMinutes: nil)) { A172Notes.audio($0) }
        for _ in 0..<5 { source.last.finish() }
        #expect(session.reader?.isAtEnd == true)
        #expect(session.resumePoint(for: drill) == nil)
        #expect(session.lastResumable(among: [drill]) == nil)
    }

    @Test func theLatestOfTwoTextsIsTheOneToGoOnWith() throws {
        let defaults = try #require(UserDefaults(suiteName: "a172-\(UUID().uuidString)"))
        let older = A172Notes.drill
        let newer = A172Notes.drill
        ReadingProgress.save(older.id, sentence: 3, defaults, now: Date(timeIntervalSince1970: 1_000))
        ReadingProgress.save(newer.id, sentence: 4, defaults, now: Date(timeIntervalSince1970: 2_000))
        let session = A172Notes.session(MockSource(), defaults: defaults)
        let last = try #require(session.lastResumable(among: [older, newer]))
        #expect(last.drill.id == newer.id && last.point.section == 2)
    }
}

/// A172: before the first sound, the model's part (going on from Senaste, the speed) and iOS's sound services.
@MainActor
@Suite struct A172StartTests {
    typealias MockSource = A78RepetitionTests.MockSource
    typealias MockTimer = A78RepetitionTests.MockTimer

    @Test func thePhoneCanBeLockedWhileTheSoundIsAskedFor() {
        let timer = MockTimer()
        let session = RepetitionSession(inputs: [], makeSource: { MockSource() }, makeTimer: { timer },
                                        defaults: UserDefaults(suiteName: "a172-\(UUID().uuidString)")!, activatesAudioSession: false)
        session.holdWhileStarting()
        #expect(session.isHolding && timer.pending?.seconds == RepetitionSession.holdSeconds,
                "the timer plays silence on the phone, so iOS does not suspend the app before the first sound")
        session.startReading(A172Notes.drill, saying: .init(repeatMinutes: nil)) { A172Notes.audio($0) }
        #expect(!session.isHolding, "the text keeps itself alive from here")
    }

    @Test func aStartThatNeverComesLetsGoAfterAMinute() {
        let timer = MockTimer()
        let session = RepetitionSession(inputs: [], makeSource: { MockSource() }, makeTimer: { timer },
                                        defaults: UserDefaults(suiteName: "a172-\(UUID().uuidString)")!, activatesAudioSession: false)
        session.holdWhileStarting()
        timer.fire()
        #expect(!session.isHolding)
        session.holdWhileStarting()
        session.stop() // Stoppa, or Spela gave up
        #expect(!session.isHolding)
    }

    @Test func aResetOfTheSoundServicesPausesAndAPressOpensTheFileAgain() throws {
        let source = MockSource()
        let session = A172Notes.session(source)
        session.startReading(A172Notes.drill, saying: .init(repeatMinutes: nil)) { A172Notes.audio($0) }
        let reader = try #require(session.reader)
        session.press(.short) // the next sentence: the paragraph's file
        let made = source.made.count
        session.mediaServicesReset()
        #expect(reader.isPaused && reader.pausedBySystem && reader.sentenceIndex == 1)
        session.press(.long)
        #expect(!reader.isPaused && source.made.count == made + 1 && source.last.url.lastPathComponent == "n1.mp3")
        #expect(session.reactivations == 1)
    }

    @Test func aSavedTextGoesOnFromTheStyckeItWasLeftIn() async throws {
        let folder = try A79A81RepetitionTests.folder("a172")
        let store = DrillStore(url: folder.appendingPathComponent("drills.json"))
        let source = MockSource()
        let defaults = try #require(UserDefaults(suiteName: "a172-\(UUID().uuidString)"))
        let session = RepetitionSession(inputs: [], makeSource: { source }, makeTimer: { MockTimer() }, defaults: defaults,
                                        activatesAudioSession: false)
        let voice = DeviceVoiceDrillAudio(folder: folder, makesSound: false)
        let model = RepetitionModel(store: store, session: session, maker: MockDrillMaker(), audio: voice,
                                    sharing: DrillShareClient(cloud: nil), remote: RemoteCommandHub(), cloud: nil,
                                    defaults: defaults)
        var notes = A172Notes.drill
        notes.said = true
        notes.noteStarts = [0, 2, 3] // the three stycken, as the list has them (D278)
        store.save(notes)
        for item in notes.items {
            try WAVWriter.write(samples: [Int16](repeating: 0, count: 1_600), sampleRate: 16_000, to: voice.url(text: item.long))
        }
        #expect(model.resumePoint(notes) == nil && model.lastResumable == nil)

        await model.sayAgain(notes, repeatMinutes: 10)
        for _ in 0..<4 { session.press(.short) } // four sentences on: the first of stycke 3
        model.end()
        let point = try #require(model.resumePoint(notes))
        #expect(point.section == 2 && point.sectionCount == 3 && point.sentence == 4)
        #expect(model.lastResumable?.drill.id == notes.id)

        await model.sayOn(notes, repeatMinutes: 10)
        #expect(session.reader?.sectionIndex == 2 && session.reader?.sentenceIndex == 4, "Fortsätt där du slutade")
        #expect(session.saying?.repeatMinutes == 10)

        model.setTempo(1.5)
        #expect(model.tempo == 1.5 && session.reader?.tempo == 1.5 && source.last.rate == 1.5)
        model.end()
    }
}

/// A172 ↔ A171: the stycken may come from the notes' own split (where each begins, and its title).
@MainActor
@Suite struct A172GivenSectionsTests {
    @Test func styckenFromTheirBeginningsAndTitles() throws {
        let parts = A172Notes.drill.readingParts // 5 parts: 1, 2, 1, 1, 1 sentences
        let sections = try #require(ReadingSections.make(parts, starts: [0, 2], titles: ["Fotosyntes", "Resten"]))
        #expect(sections.map(\.parts) == [0...1, 2...4])
        #expect(sections.map(\.firstSentence) == [0, 3])
        #expect(sections.map(\.sentenceCount) == [3, 3])
        #expect(sections.map(\.title) == ["Fotosyntes", "Resten"])
        let untitled = try #require(ReadingSections.make(parts, starts: [0, 2]))
        #expect(untitled.map(\.title) == ["Fotosyntes", "Cellandningen bryter ner sockret och…"], "the first words without a title")
    }

    @Test func beginningsThatDoNotFitAreRefused() {
        let parts = A172Notes.drill.readingParts
        #expect(ReadingSections.make(parts, starts: []) == nil)
        #expect(ReadingSections.make(parts, starts: [1, 2]) == nil, "the first stycke begins at the first part")
        #expect(ReadingSections.make(parts, starts: [0, 2, 2]) == nil)
        #expect(ReadingSections.make(parts, starts: [0, 9]) == nil)
        #expect(ReadingSections.make([], starts: [0]) == nil)
    }

    @Test func theGivenStyckenAreThePlayersStycken() {
        let source = A78RepetitionTests.MockSource()
        let parts = A172Notes.drill.readingParts
        let player = ReadingPlayer(parts: parts, audio: { A172Notes.audio($0) }, source: source,
                                   timer: A78RepetitionTests.MockTimer(),
                                   sections: ReadingSections.make(parts, starts: [0, 2], titles: ["A", "B"]))
        player.start()
        #expect(player.sections.count == 2 && player.currentSection?.title == "A")
        player.jump(toSection: 1)
        #expect(player.sectionIndex == 1 && source.last.url.lastPathComponent == "n2.mp3")
        source.last.finish()
        #expect(player.sectionIndex == 1 && source.last.url.lastPathComponent == "n3.mp3", "the stycke's next line")
        player.handle(.short)
        #expect(player.currentSection?.title == "B" && source.last.url.lastPathComponent == "n4.mp3", "2 presses: the next sentence")
    }
}

/// A172 ↔ A171 (D278): a said text's stycken are its notes' parts, one count for the list, the presses and the Lock Screen.
@MainActor
@Suite struct A172NotesPartsTests {
    private var said: Drill {
        let lines = ["Fotosyntes", "Växter gör socker av ljus.", "De behöver vatten.", "Cellandning", "Sockret bryts ner i cellen."]
        var drill = Drill.text(title: "Biologi", summary: DrillSummary(subject: "", grade: "", covers: ""),
                               parts: lines.map { DrillItem.textPart($0, part: .para) })
        drill.said = true
        drill.noteStarts = [0, 3]
        return drill
    }

    @Test func aSaidTextsStyckenAreItsNotesParts() {
        let drill = said
        let sections = ReadingSections.of(drill)
        #expect(sections.map(\.parts) == [0...2, 3...4])
        #expect(sections.map(\.firstSentence) == [0, 3])
        #expect(sections.map(\.title) == drill.noteParts.map(\.title), "the list's names are the Lock Screen's")
        #expect(sections.map(\.title) == ["Fotosyntes", "Cellandning"])
    }

    @Test func oneCountAlsoWithoutSavedBeginnings() {
        var drill = said
        drill.noteStarts = nil // a text of one part, or one from before: as its lines divide now
        #expect(ReadingSections.of(drill).count == drill.noteParts.count)
        #expect(ReadingSections.of(drill).map(\.parts.lowerBound) == drill.noteParts.map(\.lines.lowerBound))
    }

    @Test func aTextReadFromTheServerKeepsItsHeadings() {
        #expect(ReadingSections.of(A172Notes.drill).map(\.title)
                == ["Fotosyntes", "Cellandningen bryter ner sockret och…", "Kolets kretslopp"])
    }

    /// D335 (Kelly Ke111 §11): a said text is stepped by sentence, and the Lock Screen says the sentence.
    @Test func twoPressesGoToTheNextSentenceAndTheLockScreenSaysIt() throws {
        let source = A78RepetitionTests.MockSource()
        let session = A172Notes.session(source)
        let drill = said
        session.startReading(drill, saying: .init(repeatMinutes: nil)) {
            ReadingAudio(url: URL(fileURLWithPath: "/tmp/s\($0).mp3"), times: [0...4])
        }
        let reader = try #require(session.reader)
        #expect(reader.sections.count == 2)
        reader.handle(.short)
        #expect(reader.sentenceIndex == 1 && reader.sectionIndex == 0 && source.last.url.lastPathComponent == "s1.mp3")
        let shown = RepetitionSession.sayingNowPlaying(reader, notes: drill.title)
        #expect(shown.title == "Biologi" && shown.artist == "EarMind · Mening 2 av 5" && shown.album == "Biologi")
        session.stop()
    }
}
