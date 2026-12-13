import Foundation
import Testing
@testable import Lumen

/// A179 (D289): own keyword commands (D37) steer the band in "Säg i AirPods": the next clip, again, and stop. The
/// same storage, setting and matcher as D37. The mock player only; no microphone, no network, 0 ElevenLabs (D180).
@MainActor
@Suite struct A179BandCommandTests {
    private func commands(_ pairs: [(String, String)]) -> [UserCommand] {
        pairs.map { UserCommand(keyword: $0.0, instruction: $0.1) }
    }

    @Test func anOwnCommandSteersTheBandWhenItsInstructionIsOneOfTheThree() {
        #expect(BandCommands.action(ofInstruction: "nästa") == .next && BandCommands.action(ofInstruction: " Nästa klipp. ") == .next)
        #expect(BandCommands.action(ofInstruction: "next") == .next && BandCommands.action(ofInstruction: "hoppa över") == .next)
        #expect(BandCommands.action(ofInstruction: "igen") == .again && BandCommands.action(ofInstruction: "En gång till!") == .again)
        #expect(BandCommands.action(ofInstruction: "again") == .again && BandCommands.action(ofInstruction: "repeat") == .again)
        #expect(BandCommands.action(ofInstruction: "stopp") == .stop && BandCommands.action(ofInstruction: "Stoppa") == .stop && BandCommands.action(ofInstruction: "stop") == .stop)
        #expect(BandCommands.action(ofInstruction: "förklara fission och jämför med fusion") == nil, "an instruction for answers is D37 as before")
        #expect(BandCommands.action(ofInstruction: "nästa gång ska du förklara mer") == nil, "the whole instruction, not a word in it")
        #expect(BandCommands.action(ofInstruction: "") == nil)
    }

    @Test func theUsersOwnWordIsHeardWithD37sMatcher() {
        let own = commands([("vidare", "nästa"), ("repris", "igen"), ("tack det räcker", "stopp"), ("fission", "förklara fission")])
        #expect(BandCommands.steering(own).map(\.action) == [.next, .again, .stop])
        #expect(BandCommands.action(heard: "vidare", commands: own) == .next)
        #expect(BandCommands.action(heard: "Vidare!", commands: own) == .next)
        #expect(BandCommands.action(heard: "videre", commands: own) == .next, "a small slip of the recognition is forgiven (D37)")
        #expect(BandCommands.action(heard: "repris", commands: own) == .again)
        #expect(BandCommands.action(heard: "okej tack det räcker nu", commands: own) == .stop, "a keyword of several words")
        #expect(BandCommands.action(heard: "fission", commands: own) == nil, "a command for answers does not steer the band")
        #expect(BandCommands.action(heard: "nästa", commands: own) == nil, "only the user's own words: the instruction's word is not a keyword")
        #expect(BandCommands.action(heard: "vad är klockan", commands: own) == nil)
        #expect(BandCommands.action(heard: "vidare", commands: []) == nil)
    }

    /// The whole way: the words steer a band that plays, through the same player as the presses.
    @Test func theWordsSteerABandThatPlays() async throws {
        let stage = try A174.Stage()
        let folder = try A79A81RepetitionTests.folder("a179")
        let store = CommandStore(directory: folder)
        store.save(keyword: "vidare", instruction: "nästa")
        store.save(keyword: "repris", instruction: "igen")
        store.save(keyword: "tack det räcker", instruction: "stopp")
        store.save(keyword: "fission", instruction: "förklara fission")
        stage.model.ownCommands = store
        #expect(stage.model.steer(heard: "vidare") == nil, "nothing plays: the word means nothing here")

        await stage.band.startRecording()
        let first = try #require(stage.band.stopRecording())
        await stage.band.startRecording()
        let second = try #require(stage.band.stopRecording())
        await stage.band.startRecording()
        stage.band.stopRecording()
        #expect(await stage.band.play(.untilStopped) == .playing)
        #expect(stage.band.playing?.clip == 1 && stage.model.steersByCommand)

        #expect(stage.model.steer(heard: "vidare") == .next)
        #expect(stage.band.playing?.clip == 2 && stage.source.last.url.lastPathComponent == second.file, "the next clip")
        let playing = stage.source.last
        playing.currentTime = 2 // two seconds into the clip
        #expect(stage.model.steer(heard: "repris") == .again)
        #expect(stage.band.playing?.clip == 2 && playing.currentTime < 0.5 && playing.isPlaying, "the same clip from its beginning")
        #expect(stage.source.last === playing && playing.url.lastPathComponent == second.file, "the file that was open, moved back")
        #expect(stage.model.steer(heard: "fission") == nil && stage.band.playing?.clip == 2, "not a word for the band")
        #expect(stage.model.steer(heard: "tack det räcker") == .stop)
        #expect(stage.session.reader == nil && stage.band.playing == nil && !stage.model.steersByCommand, "Stoppa")
        #expect(stage.model.steer(heard: "vidare") == nil)
        _ = first
    }

    @Test func theWordsSteerALoneTextToo() async throws {
        let stage = try A174.Stage()
        let store = CommandStore(directory: try A79A81RepetitionTests.folder("a179"))
        store.save(keyword: "repris", instruction: "igen")
        store.save(keyword: "nog nu", instruction: "stopp")
        stage.model.ownCommands = store
        try stage.voiced(["Ett.", "Två."])
        await stage.model.say("Ett.\n\nTvå.", repeatMinutes: 15)
        #expect(stage.model.steersByCommand)
        stage.source.last.finish()
        #expect(stage.session.reader?.sectionIndex == 1)
        // D335 (Kelly Ke111 §11): "igen" is the sentence that was just read. "Två." has only just begun: "Ett." again.
        #expect(stage.model.steer(heard: "repris") == .again && stage.session.reader?.sentenceIndex == 0)
        stage.source.last.currentTime = 4 // well into a sentence: that sentence again
        #expect(stage.model.steer(heard: "repris") == .again && stage.session.reader?.sentenceIndex == 0)
        #expect(stage.source.last.currentTime == 0 && stage.source.last.isPlaying)
        #expect(stage.model.steer(heard: "nog nu") == .stop && stage.session.reader == nil)
    }
}
