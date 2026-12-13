import AppIntents
import Foundation
import Testing
@testable import Lumen

/// A181 (D295): Siri and Genvägar steer what plays in "Säg i AirPods": next clip, the clip again, Stoppa, and play
/// the band. The intents go the same way as the presses on the AirPods. No microphone in the app, the mock player
/// only, no network, 0 ElevenLabs (D180).
///
/// One at a time: the intents reach the app through `BandRemote.current`, which every test here sets.
@MainActor
@Suite(.serialized) struct A181BandIntentTests {
    /// A band of own recordings that plays without end, wired as the app wires it.
    private func playing(clips: Int) async throws -> A174.Stage {
        let stage = try A174.Stage()
        for _ in 0..<clips {
            await stage.band.startRecording()
            stage.band.stopRecording()
        }
        #expect(await stage.band.play(.untilStopped) == .playing)
        #expect(stage.band.playing?.clip == 1)
        return stage
    }

    private func wire(_ stage: A174.Stage) {
        BandRemote.current = .make(model: stage.model, band: stage.band)
    }

    @Test func nextClipBySiriIsTwoPressesOnTheAirPods() async throws {
        let pressed = try await playing(clips: 3)
        let asked = try await playing(clips: 3)
        pressed.session.remote(.next) // two presses
        wire(asked)
        _ = try await NextBandClipIntent().perform()
        #expect(asked.band.playing?.clip == 2 && asked.band.playing?.of == 3)
        #expect(asked.band.playing?.clip == pressed.band.playing?.clip, "the same place as after the presses")
        #expect(asked.source.last.url.lastPathComponent == asked.store.clips[1].file && asked.source.last.isPlaying)
        #expect(asked.source.made.count == pressed.source.made.count, "and by the same way: one new file opened")

        // On the last clip the band goes round, as it does for the presses.
        pressed.session.remote(.next)
        pressed.session.remote(.next)
        _ = try await NextBandClipIntent().perform()
        _ = try await NextBandClipIntent().perform()
        #expect(asked.band.playing?.clip == pressed.band.playing?.clip)
        #expect(asked.session.reader?.isAtEnd == pressed.session.reader?.isAtEnd)
    }

    @Test func theClipAgainStartsTheSameClipFromItsBeginning() async throws {
        let stage = try await playing(clips: 3)
        wire(stage)
        _ = try await NextBandClipIntent().perform()
        let player = stage.source.last
        player.currentTime = 2 // two seconds into clip 2
        _ = try await RepeatBandClipIntent().perform()
        #expect(stage.band.playing?.clip == 2 && player.currentTime < 0.5 && player.isPlaying)
        #expect(stage.source.last === player, "the file that was open, moved back")
    }

    /// D335: two presses step by sentence in a text clip (Kelly Ke111 §11). Siri's two are named after the clip and
    /// keep to it.
    @Test func inTextClipsSiriStillStepsByClip() async throws {
        let stage = try A174.Stage()
        try stage.voiced(["Ett.", "Två.", "Tre.", "Fyra."])
        stage.band.addText("Ett.\nTvå.")
        stage.band.addText("Tre.\nFyra.")
        #expect(await stage.band.play(.untilStopped) == .playing)
        wire(stage)
        _ = try await NextBandClipIntent().perform()
        #expect(stage.band.playing?.clip == 2, "the next clip, not the next sentence of the first")
        #expect(stage.source.last.url.lastPathComponent == stage.voice.url(text: "Tre.").lastPathComponent)
        stage.session.press(.short) // two presses: the clip's second sentence
        #expect(stage.source.last.url.lastPathComponent == stage.voice.url(text: "Fyra.").lastPathComponent)
        _ = try await RepeatBandClipIntent().perform()
        #expect(stage.band.playing?.clip == 2 && stage.source.last.isPlaying)
        #expect(stage.source.last.url.lastPathComponent == stage.voice.url(text: "Tre.").lastPathComponent, "the clip from its beginning")
        // On the last clip the band goes round.
        _ = try await NextBandClipIntent().perform()
        #expect(stage.band.playing?.clip == 1 && stage.session.readingLap == 2)
        stage.model.end()
    }

    @Test func stopIsStoppa() async throws {
        let stage = try await playing(clips: 2)
        wire(stage)
        _ = try await StopBandIntent().perform()
        #expect(stage.session.reader == nil && stage.band.playing == nil)
    }

    /// Siri says so, and nothing is started by a word that only steers.
    @Test func whenNothingPlaysTheThreeSaySo() async throws {
        let stage = try A174.Stage()
        await stage.band.startRecording()
        stage.band.stopRecording()
        wire(stage)
        await #expect(throws: BandIntentError.nothingPlays) { _ = try await NextBandClipIntent().perform() }
        await #expect(throws: BandIntentError.nothingPlays) { _ = try await RepeatBandClipIntent().perform() }
        await #expect(throws: BandIntentError.nothingPlays) { _ = try await StopBandIntent().perform() }
        #expect(stage.session.reader == nil && stage.source.made.isEmpty)

        // After Stoppa too.
        #expect(await stage.band.play(.untilStopped) == .playing)
        _ = try await StopBandIntent().perform()
        await #expect(throws: BandIntentError.nothingPlays) { _ = try await NextBandClipIntent().perform() }
    }

    /// "Spela bandet" is the Spela button with the app's own choices: now, and once.
    @Test func playTheBandPlaysItNowAndOnce() async throws {
        let stage = try A174.Stage()
        wire(stage)
        await #expect(throws: BandIntentError.empty) { _ = try await PlayBandIntent().perform() }

        for _ in 0..<2 {
            await stage.band.startRecording()
            stage.band.stopRecording()
        }
        _ = try await PlayBandIntent().perform()
        #expect(stage.band.playing?.clip == 1 && stage.band.playing?.of == 2 && stage.source.last.isPlaying)
        stage.source.last.finish()
        #expect(stage.band.playing?.clip == 2)
        stage.source.last.finish()
        #expect(stage.band.playing == nil, "once: the band does not begin again")
    }

    /// A text whose sound is not made yet costs credits. In the app the cost stands on the screen before Spela;
    /// Siri shows nothing, so nothing is spent: Siri says what it costs and where to start it.
    @Test func playTheBandNeverSpendsCreditsUnseen() async throws {
        let stage = try A174.Stage()
        #expect(stage.band.addText("Sju gånger sju är fyrtionio.") != nil)
        stage.band.costOf = { _, _ in 7 }
        wire(stage)
        await #expect(throws: BandIntentError.costs(7)) { _ = try await PlayBandIntent().perform() }
        #expect(stage.session.reader == nil && stage.band.playing == nil && stage.source.made.isEmpty)

        // Free (the sound exists, or the phone's own voice reads): it plays.
        stage.band.costOf = { _, _ in nil }
        try stage.voiced(["Sju gånger sju är fyrtionio."])
        _ = try await PlayBandIntent().perform()
        #expect(stage.session.reader != nil)
    }

    /// What the app answers Spela with is what Siri says.
    @Test func aRefusalIsSaidAsTheAppSaysIt() async throws {
        BandRemote.current = BandRemote(steer: { _ in false }, cost: { nil }, play: { .refused("Krediterna är slut.") })
        await #expect(throws: BandIntentError.refused("Krediterna är slut.")) { _ = try await PlayBandIntent().perform() }
        #expect(String(localized: BandIntentError.refused("Krediterna är slut.").localizedStringResource) == "Krediterna är slut.")

        BandRemote.current = nil
        await #expect(throws: BandIntentError.notReady) { _ = try await PlayBandIntent().perform() }
        await #expect(throws: BandIntentError.notReady) { _ = try await StopBandIntent().perform() }
    }

    @Test func everyAnswerSiriGivesIsASentence() {
        let all: [BandIntentError] = [.nothingPlays, .empty, .costs(12), .notReady]
        let lines = all.map { String(localized: $0.localizedStringResource) }
        #expect(lines.allSatisfy { $0.count > 10 && $0.hasSuffix(".") })
        #expect(Set(lines).count == lines.count)
        #expect(lines[2].contains("12"), "the cost is said")
    }

    /// iOS takes at most ten App Shortcuts from an app; the four for the band are among them.
    @Test func theShortcutsFitInWhatIOSAllows() {
        #expect(LumenShortcuts.appShortcuts.count == 8)
        #expect(LumenShortcuts.appShortcuts.count <= 10)
    }
}
