import Foundation
import Testing
@testable import Lumen

/// A178 (Aron on his phone, the main build of 2026-12-01): "Spela in … det fungerar bra. Men sen när jag vill ta
/// bort dem och göra en annan, så kan jag bara ta bort dem. Jag kan inte skapa en annan." What the user did, as far
/// as it can be done without a screen: record, remove the clip or clips, and record again; and what stands on the
/// screen in each step. One more clip must always be one press away, and with the last clip gone the three choices
/// are back at once. A pretend recorder: no microphone, no network, 0 ElevenLabs.
@MainActor
@Suite struct A178RecordAgainTests {
    private let offered = SayStart.choices(clips: true)

    private func front(_ band: SayBandModel) -> SayStart.Front {
        SayStart.front(clips: band.clips.count, waits: band.later != nil)
    }

    @Test func afterTheClipsAreRemovedTheChoicesAreBackAndOneCanRecordAgain() async throws {
        let rig = try A174.Rig()
        let band = rig.band
        #expect(front(band) == SayStart.Front(band: false, bigChoices: true, addRow: false), "nothing yet: the three big choices")

        // "Spela in": the first recording.
        await band.startRecording()
        #expect(band.isRecording && band.problem == nil)
        let first = try #require(band.stopRecording())
        #expect(band.clips.map(\.id) == [first.id])
        #expect(front(band) == SayStart.Front(band: true, bigChoices: false, addRow: true), "the band, and on it the way to one more")

        // One more, from the band.
        await band.startRecording()
        let second = try #require(band.stopRecording())
        #expect(band.clips.count == 2 && front(band).addRow)

        // "Ta bort" on the first: one clip is left, and the way to another is still there.
        band.remove(first.id)
        #expect(band.clips.map(\.id) == [second.id])
        #expect(front(band) == SayStart.Front(band: true, bigChoices: false, addRow: true))

        // "Ta bort" on the last: the three choices are back at once, and nothing of the band stands in their way.
        band.remove(second.id)
        #expect(band.clips.isEmpty && band.later == nil && band.problem == nil)
        #expect(front(band) == SayStart.Front(band: false, bigChoices: true, addRow: false))
        #expect(SayStart.face(chosen: nil, plays: false, offered: offered) == .choices)
        #expect(SayStart.face(chosen: .record, plays: false, offered: offered) == .open(.record), "Spela in opens again")

        // … and recording works again.
        await band.startRecording()
        #expect(band.isRecording && band.problem == nil)
        let third = try #require(band.stopRecording())
        #expect(band.clips.map(\.id) == [third.id] && front(band).band)
    }

    /// "Spela in igen" in a clip's menu: the old recording goes, and a new one takes its place.
    @Test func recordAgainReplacesTheRecording() async throws {
        let rig = try A174.Rig()
        let band = rig.band
        await band.startRecording()
        let old = try #require(band.stopRecording())
        band.remove(old.id)
        await band.startRecording()
        let new = try #require(band.stopRecording())
        #expect(band.clips.map(\.id) == [new.id] && new.id != old.id)
    }

    /// A band that only waits for its time (its clips cannot be none then, but the rule holds on its own).
    @Test func theBandStandsWhileItHasClipsOrWaits() {
        #expect(SayStart.front(clips: 0, waits: true) == SayStart.Front(band: true, bigChoices: false, addRow: false))
        #expect(SayStart.front(clips: 3, waits: true).addRow)
    }

    @Test func theChoicesOnTheBandHaveOneWordEach() {
        #expect(SayChoice.allCases.map { SayStartText.short($0) } == ["Skriv", "Spela in", "Video"])
        #expect(SayStartText.addMore == "Lägg till en text till") // Kelly §19.2
        func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }
        #expect(en("Skriv") == "Write" && en("Spela in") == "Record" && en("Video") == "Video")
        #expect(en("Lägg till en text till") == "Add another text")
    }

    /// D313 (the VoiceOver pass): every clip on the band has the same two buttons, and they all said the same
    /// ("Lyssna", "Mer om klippet"). Each says which clip it is for.
    @Test func aClipsButtonsSayWhichClipTheyAreFor() {
        #expect(SayStartText.spoken(SayStartText.clipActions, clip: "Fotosyntesen") == "Mer om klippet, Fotosyntesen")
        #expect(SayStartText.spoken(SayStartText.listen, clip: "Inspelning 0:42") == "Lyssna, Inspelning 0:42")
        #expect(SayStartText.spoken(SayStartText.listen, clip: "  ") == "Lyssna", "a clip without a name: the button's own word")
    }
}
