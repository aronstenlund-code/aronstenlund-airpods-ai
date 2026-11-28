import Foundation
import Testing
@testable import Lumen

/// A172, red first against main (existing API only): in "Säg i AirPods" 2 presses go to the next stycke (not the next
/// sentence), a new speed is heard at once, and the Lock Screen's Play never pauses.
@MainActor
@Suite struct A172RedTests {
    typealias MockSource = A78RepetitionTests.MockSource

    @Test func twoPressesGoToTheNextStycke() throws {
        let source = MockSource()
        let session = A172Notes.session(source)
        session.startReading(A172Notes.drill, saying: .init(repeatMinutes: nil)) { A172Notes.audio($0) }
        let reader = try #require(session.reader)
        #expect(source.last.url.lastPathComponent == "n0.mp3")
        session.press(.short)
        #expect(reader.position?.part == 2, "the next stycke (the paragraph without a heading), not the next sentence")
        #expect(source.last.url.lastPathComponent == "n2.mp3")
    }

    @Test func aNewSpeedIsHeardAtOnce() throws {
        let source = MockSource()
        let session = A172Notes.session(source)
        session.startReading(A172Notes.drill, saying: .init(repeatMinutes: nil)) { A172Notes.audio($0) }
        let reader = try #require(session.reader)
        #expect(source.last.rate == 1)
        reader.tempo = 1.5
        #expect(source.last.rate == 1.5, "in the file that plays, not only from the next part")
    }

    @Test func theLockScreensPlayNeverPauses() async throws {
        let source = MockSource()
        let hub = RemoteCommandHub()
        let session = A172Notes.session(source, inputs: [AirPodsRepetitionInput(hub: hub)])
        session.startReading(A172Notes.drill, saying: .init(repeatMinutes: nil)) { A172Notes.audio($0) }
        let reader = try #require(session.reader)
        await hub.route(.play)
        #expect(!reader.isPaused, "Play while it plays changes nothing")
        await hub.route(.pause)
        #expect(reader.isPaused)
        await hub.route(.pause)
        #expect(reader.isPaused, "Pause while paused changes nothing")
        await hub.route(.play)
        #expect(!reader.isPaused)
        session.stop()
    }
}
