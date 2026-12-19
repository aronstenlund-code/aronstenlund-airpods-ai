import Foundation
import Testing
@testable import Lumen

/// A173 (D280, Aron 2026-11-30; Kelly Ke99 `docs/design/sag-enkelt.md`): Säg i AirPods so simple that a child
/// understands it. One question, three big choices, "När?" and "Hur länge?", and one button that says exactly what
/// happens. "Skriv åt mig" and "Sammanfatta" (Kevin's K126) make the text, so one never has to record anything
/// oneself. Everything else is one step in.
/// A pretend server and a pretend phone model only: no model call, no sound, 0 ElevenLabs characters (D180).
@MainActor
@Suite struct A173SayStartTests {
    typealias Phone = A163CompressTests.Phone

    @MainActor final class Server: TextWriting {
        var written: Result<String, ShortenFailure> = .success("Fotosyntesen\nVäxter gör socker och syre av koldioxid, vatten och ljus.")
        var summary: Result<String, ShortenFailure> = .success(A163CompressTests.short)
        private(set) var topics: [String] = []
        private(set) var texts: [String] = []

        func write(about topic: String) async -> Result<String, ShortenFailure> {
            topics.append(topic)
            return written
        }
        func summarize(_ text: String) async -> Result<String, ShortenFailure> {
            texts.append(text)
            return summary
        }
    }

    private func writer(_ server: Server, _ phone: Phone) -> SayWriter {
        // D286 (A175): the phone's own model is only asked after the crisis check; a small file in K129's form.
        SayWriter(server: server, phone: phone, crisis: A175.crisis, language: { "sv" })
    }

    // MARK: The question and the three choices

    @Test func theScreenIsOneQuestionAndThreeChoices() {
        #expect(SayStartText.question == "Vad vill du höra i örat?")
        #expect(SayChoice.allCases == [.write, .record, .video])
        #expect(SayChoice.allCases.map { SayStartText.title($0) } == ["Skriv eller klistra in", "Spela in", "Bifoga en video"])
        #expect(SayStartText.line(.write) == "Skriv själv, eller låt oss skriva åt dig.")
        #expect(SayStartText.line(.record) == "Din egen röst, gratis.", "D281: no made voice and no credits")
        #expect(SayStartText.recordPrompt == "Spela in här vad du vill säga.")
        #expect(SayStartText.line(.video) == "Ljudet spelas i dina AirPods.", "Ke111 §2")
        #expect(SayChoice.allCases.map(\.symbol) == ["square.and.pencil", "mic", "video"])
        let offered = SayStart.choices(clips: true)
        #expect(offered == SayChoice.allCases)
        #expect(SayStart.face(chosen: nil, plays: false, offered: offered) == .choices, "nothing is opened before a choice")
        #expect(SayStart.face(chosen: .write, plays: false, offered: offered) == .open(.write))
        #expect(SayStart.face(chosen: .video, plays: false, offered: offered) == .open(.video))
        #expect(SayStart.face(chosen: .write, plays: true, offered: offered) == .playing, "what plays is always shown")
        #expect(SayStart.face(chosen: nil, plays: true, offered: offered) == .playing)
        #expect(SayStart.canClose(offered: offered))
    }

    /// Until the phone can play clips (A174) there is one choice, and a question with one answer is not asked.
    @Test func withOnlyTheTextOnOfferTheFieldIsOpenAtOnce() {
        let offered = SayStart.choices(clips: false)
        #expect(offered == [.write])
        #expect(SayStart.face(chosen: nil, plays: false, offered: offered) == .open(.write))
        #expect(SayStart.face(chosen: .record, plays: false, offered: offered) == .open(.write), "a choice that is not on offer opens nothing")
        #expect(!SayStart.canClose(offered: offered))
    }

    // MARK: När? and Hur länge?

    /// D281 (Aron 2026-11-30): one press on Spela is enough. Now and once are chosen until one says otherwise.
    @Test func itPlaysNowAndOnceUnlessOneSaysOtherwise() {
        #expect(SayHowLong.allCases == [.once, .quarter, .hour])
        #expect(SayHowLong.once.repeatMinutes == nil && SayHowLong.quarter.repeatMinutes == 15 && SayHowLong.hour.repeatMinutes == 60)
        #expect(SayHowLong.chosen(stored: SayHowLong.notChosen) == .once)
        #expect(SayHowLong.chosen(stored: 60) == .hour, "what one chose stands")
        #expect(SayHowLong.chosen(stored: 15) == .quarter)
        #expect(SayHowLong.chosen(stored: 10) == .minutes(10), "D287: any length can be chosen")
        #expect(SayHowLong.chosen(stored: 100_000) == .once, "nothing that long is on offer")
        #expect(SayWhen.allCases.first == .now)
        #expect(SayHowLong.allCases.map { SayStartText.title($0) } == ["En gång", "I en kvart", "I en timme"])
        #expect(SayWhen.allCases.map { SayStartText.title($0) } == ["Nu", "Om en timme"])
        #expect(SayStartText.when == "När?" && SayStartText.howLong == "Hur länge?")
    }

    @Test func theButtonSaysExactlyWhatHappens() {
        #expect(SayStartText.play(.now, .once) == "Spela nu")
        #expect(SayStartText.play(.now, .quarter) == "Spela i en kvart")
        #expect(SayStartText.play(.now, .hour) == "Spela i en timme")
        #expect(SayStartText.play(.inAnHour, .once) == "Spela om en timme")
        #expect(SayStartText.play(.inAnHour, .quarter) == "Spela om en timme, i en kvart")
        #expect(SayStartText.play(.inAnHour, .hour) == "Spela om en timme, i en timme")
        #expect(SayStartText.cost(0) == "Gratis")
        #expect(SayStartText.cost(120) == "Kostar 120 krediter. Upprepningar är gratis.")
        #expect(NoteText.phoneVoice == "Läses med telefonens röst – gratis")
        // Nothing is promised to begin by itself with the phone locked before it is tried on a phone (Ke99 §9).
        #expect(SayStartText.laterReminder == "Om en timme får du en påminnelse. Tryck på den, så börjar det.")
    }

    /// D281: "Om en timme" shows a clear countdown, and what waits is on the screen all the time.
    @Test func whatWaitsForItsTimeIsShownWithACountdown() {
        // The card's countdown has the Lock Screen's words (A174).
        #expect(SayBandText.startsIn(3_540) == "Startar om 59 min")
        #expect(SayBandText.startsIn(20) == "Startar strax")
        #expect(SayStart.showsBand(clips: 0, waits: false) == false)
        #expect(SayStart.showsBand(clips: 2, waits: false) && SayStart.showsBand(clips: 0, waits: true))
        #expect(SayStartText.playing(clip: 2, of: 3) == "Spelar i AirPods · Klipp 2 av 3")
    }

    // MARK: Skriv åt mig (K126)

    @Test func writeForMePutsATextAboutTheSubjectInTheField() async {
        let server = Server(), phone = Phone()
        let result = await writer(server, phone).write(about: "  fotosyntesen för åk 8 ")
        #expect(result == .wrote("Fotosyntesen\nVäxter gör socker och syre av koldioxid, vatten och ljus."))
        #expect(server.topics == ["fotosyntesen för åk 8"])
        #expect(phone.asked.isEmpty)
    }

    /// When the server cannot write, one line says so. D286 (A175): only when its model is down (503 `provider_*`)
    /// does the phone's own model write instead; that is tested in `A175PhoneWriterTests`.
    @Test func whenTheServerCannotWriteOneLineSaysWhyAndThePhonesModelIsNotAsked() async {
        let server = Server(), phone = Phone()
        server.written = .failure(.notOnServer)
        #expect(await writer(server, phone).write(about: "glosor vecka 12") == .failed(SayStartText.writeFailed))
        server.written = .failure(.offline)
        #expect(await writer(server, phone).write(about: "glosor vecka 12") == .failed(NetworkStatus.noNetworkLine))
        server.written = .failure(.refused("Det här kostar 40 krediter. Du har 12 kvar."))
        #expect(await writer(server, phone).write(about: "glosor vecka 12") == .failed("Det här kostar 40 krediter. Du har 12 kvar."))
        server.written = .success("  \n")
        #expect(await writer(server, phone).write(about: "glosor vecka 12") == .failed(SayStartText.writeFailed), "an empty answer is nothing")
        #expect(phone.asked.isEmpty)
        // Nothing to write about: the server is not asked.
        let before = server.topics.count
        #expect(await writer(server, phone).write(about: "   ") == .failed(SayStartText.writeFailed))
        #expect(server.topics.count == before)
        #expect(SayStartText.writeFailed == "Det gick inte att skriva just nu. Försök igen om en stund, eller skriv själv.")
    }

    // MARK: Sammanfatta (K126)

    @Test func summarizeMakesTheTextShorterAndUndoGivesItBack() async {
        let server = Server(), phone = Phone()
        let long = A163CompressTests.long
        let outcome = await writer(server, phone).summarize(long)
        #expect(outcome == .shortened(A163CompressTests.short, by: .server))
        #expect(server.texts == [long] && phone.asked.isEmpty)
        var field = SayCompression()
        var text = field.took(outcome, for: long, saying: SayStartText.summarized)
        #expect(text == A163CompressTests.short && field.canUndo)
        #expect(field.note == "Kortare nu. Ändra om du vill.", "no counting of characters on the first screen")
        text = field.undo() ?? text
        #expect(text == long)
        #expect(SayCompression.offers(long) && !SayCompression.offers("Kort text."), "Sammanfatta is offered for a long text only")
    }

    /// As Komprimera (D258): a summary takes only what the text says, so the phone's own model may make it when the
    /// server cannot. Nothing is counted for the phone's work.
    @Test func thePhonesModelSummarizesWhenTheServerCannot() async {
        let server = Server(), phone = Phone()
        server.summary = .failure(.modelDown)
        #expect(await writer(server, phone).summarize(A163CompressTests.long) == .shortened("Växter gör socker av koldioxid, vatten och ljus.", by: .phone))
        #expect(phone.asked.first?.instructions.contains("nothing that is not in the text") == true, "the server's rule, from the file (K129)")
        phone.languages = []
        #expect(await writer(server, phone).summarize(A163CompressTests.long) == .failed(SayStartText.summarizeFailed))
        server.summary = .failure(.offline)
        #expect(await writer(server, phone).summarize(A163CompressTests.long) == .failed(NetworkStatus.noNetworkLine))
        server.summary = .failure(.refused("Vänta en stund."))
        #expect(await writer(server, phone).summarize(A163CompressTests.long) == .failed("Vänta en stund."))
        server.summary = .success(A163CompressTests.long + " Och mer.")
        #expect(await writer(server, phone).summarize(A163CompressTests.long) == .failed(SayCompressText.noGain), "a summary that is not shorter is not used")
    }

    // MARK: The small line under the button, and the card while it plays

    @Test func theLineUnderTheButtonSaysTheCostInPlainWords() {
        #expect(SayText.buttonCostLine(cost: 120, left: 500, subscription: nil) == "Kostar 120 krediter. Upprepningar är gratis.")
        #expect(SayText.buttonCostLine(cost: 0, left: 500, subscription: nil) == "Gratis", "the sound is already made")
        // The credits do not cover it: the line that leads to more of them stands as it was (A134).
        #expect(SayText.buttonCostLine(cost: 120, left: 88, subscription: nil) == "120 krediter · du har 88")
    }

    @Test func aTextReadOnceHasNoTimeThatCountsDown() {
        #expect(SayStartText.playsOnce == "Spelas en gång")
        #expect(SayText.spokenPlaying(voice: "Astrid", secondsLeft: 0, paused: false, once: true) == "Spelar i AirPods med Astrid, en gång")
        #expect(SayText.spokenPlaying(voice: "Astrid", secondsLeft: 430, paused: false) == "Spelar i AirPods med Astrid, 7 minuter kvar")
    }

    /// Toby (T64, K124): while the voice service is out the card said the cloud voice's name. It says who reads.
    @Test func whileThePhoneReadsTheCardSaysThePhonesVoice() {
        #expect(SayText.phoneVoiceName == "Telefonens röst")
        #expect(SayText.playingLine(voice: SayText.phoneVoiceName, part: (2, 3)) == "Spelar i AirPods · Telefonens röst · Stycke 2 av 3")
        // Kelly (2026-12-09): a voice's own name ("Astrid") says nothing to a new user and made the line three rows:
        // the card does not show it. That the phone's own voice reads is still said (it is why it sounds different).
        #expect(SayText.shownVoice("Astrid", phoneReads: false) == nil)
        #expect(SayText.shownVoice(SayText.phoneVoiceName, phoneReads: true) == "Telefonens röst")
        #expect(SayText.shownVoice(nil, phoneReads: false) == nil)
        #expect(SayText.playingLine(voice: SayText.shownVoice("Astrid", phoneReads: false), part: (2, 2)) == "Spelar i AirPods · Stycke 2 av 2")
    }

    // MARK: The wait after Spela (Toby's T64 finding, 2026-12-01)

    /// The server answered Starta after 23 s; the card then gave up 12 s before the phone's own voice had made the
    /// sound, because the wait for the first sound was counted from the press. Each wait has its own time.
    @Test func theFirstSoundIsWaitedForFromWhenTheServerAnsweredAndThePhonesVoiceFromWhenItTookOver() {
        let pressed = ContinuousClock.now
        var clock = SayWaitClock(pressed: pressed)
        // The server has not answered: the time counts from the press.
        clock.look(onCard: false, phoneReads: false, now: pressed.advanced(by: .seconds(20)))
        #expect(clock.elapsed(at: pressed.advanced(by: .seconds(20))) == .seconds(20))
        // It answers after 23 s and the card waits for the first sound: that wait begins now.
        clock.look(onCard: true, phoneReads: false, now: pressed.advanced(by: .seconds(23)))
        #expect(clock.elapsed(at: pressed.advanced(by: .seconds(30))) == .seconds(7))
        #expect(SayText.wait(after: clock.elapsed(at: pressed.advanced(by: .seconds(43))), online: true) == .slow, "20 s of waiting for sound, not 43")
        // Looked at again: the clock does not begin once more.
        clock.look(onCard: true, phoneReads: false, now: pressed.advanced(by: .seconds(40)))
        #expect(clock.elapsed(at: pressed.advanced(by: .seconds(43))) == .seconds(20))
        // The voice service is out and the phone's own voice takes over 55 s after the press: it gets its own time,
        // and nothing is said to take longer than usual meanwhile.
        clock.look(onCard: true, phoneReads: true, now: pressed.advanced(by: .seconds(55)))
        #expect(clock.elapsed(at: pressed.advanced(by: .seconds(65))) == .seconds(10))
        #expect(clock.says(.slow) == .quiet && clock.says(.gaveUp) == .gaveUp && clock.says(.quiet) == .quiet)
        // Without the phone's voice the line is said as before.
        #expect(SayWaitClock(pressed: pressed).says(.slow) == .slow)
    }

    // MARK: Kelly's review of the pictures (2026-12-01)

    /// A text is called by its first line under Senaste and on the band: a heading stands alone.
    @Test func aTextIsCalledByItsFirstLine() {
        #expect(SayText.name("Fotosyntesen\nVäxter gör socker och syre av koldioxid.") == "Fotosyntesen")
        #expect(SayText.name("\n  Glosor vecka 12  \nhund – dog") == "Glosor vecka 12")
        #expect(SayText.name("En enda lång rad som inte får plats i en kapsel alls") == "En enda lång rad som in…")
        #expect(SayText.name("") == "")
    }

    @Test func theSmallButtonsUnderMerHaveWords() {
        #expect(SayStartText.addFile == "Lägg till fil")
        #expect(SayStartText.speed("1,0×") == "Hastighet 1,0×")
        let en = AppLanguage.en.bundle.localizedString(forKey: "Hastighet %@", value: "(missing)", table: nil)
        #expect(String(format: en, "1.0×") == "Speed 1.0×")
    }

    /// D289: the row "Egna kommandon" under Mer is hidden until one's own words steer the band (A179).
    @Test func ownCommandsAreNotOfferedInSayUntilTheySteerTheBand() {
        #expect(SayStart.showsOwnCommands == false)
    }

    // MARK: One step in

    /// What "Mer" hides is said on its button when it is not as usual, so nothing changes the sound unseen.
    @Test func moreSaysWhatIsNotAsUsual() {
        #expect(SayStart.changed(voice: nil, style: "", tempo: nil) == nil)
        #expect(SayStart.changed(voice: "Astrid", style: "", tempo: nil) == "Astrid")
        #expect(SayStart.changed(voice: "Astrid", style: "lugn, långsam", tempo: "1,5×") == "Astrid · lugn · 1,5×")
        #expect(SayStart.changed(voice: nil, style: "viskande", tempo: nil) == "viskande")
        #expect(SayStartText.more == "Mer")
    }

    // MARK: The words in English (Ke99 §8)

    @Test func theWordsAreKellysInEnglish() {
        func en(_ key: String) -> String { AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil) }
        #expect(en("Vad vill du höra i örat?") == "What do you want to hear in your ear?")
        #expect(en("Skriv eller klistra in") == "Type or paste")
        #expect(en("Skriv själv, eller låt oss skriva åt dig.") == "Type it yourself, or let us write it for you.")
        #expect(en("Spela in här vad du vill säga.") == "Record what you want to say here.")
        #expect(en("Din egen röst, gratis.") == "Your own voice, free.")
        #expect(en("Ljudet stannar på din telefon. Det är gratis.") == "The sound stays on your phone. It's free.")
        #expect(en("Vi tar bara ljudet. Videon lämnar inte din telefon. Det är gratis.") == "We only take the sound. The video doesn't leave your phone. It's free.")
        #expect(en("Lägg till en text till") == "Add another text" && en("Flytta upp") == "Move up" && en("Flytta ned") == "Move down")
        #expect(en("Bifoga en video") == "Attach a video")
        #expect(en("Ljudet spelas i dina AirPods.") == "The sound plays in your AirPods.") // Ke111 §2
        #expect(en("Skriv eller klistra in dina anteckningar") == "Type or paste your notes") // Ke111 §2
        #expect(en("Skriv åt mig") == "Write it for me" && en("Sammanfatta") == "Summarize")
        #expect(en("Vad ska det handla om?") == "What's it about?") // Kelly 2026-12-09: the longer one was cut on an iPhone SE
        #expect(en("Fota") == "Snap") // Ke111 §2
        #expect(en("Nu") == "Now" && en("Om en timme") == "In an hour")
        #expect(en("En gång") == "Once" && en("I en kvart") == "For 15 minutes" && en("I en timme") == "For an hour")
        #expect(en("Spela nu") == "Play now" && en("Spela i en kvart") == "Play for 15 minutes" && en("Spela om en timme") == "Play in an hour")
        #expect(en("Gratis") == "Free")
        #expect(String(format: en("Kostar %@. Upprepningar är gratis."), "120 credits") == "Costs 120 credits. Repeats are free.")
        #expect(en("Läses med telefonens röst – gratis") == "Read with the phone's voice – free")
        #expect(en("Mer") == "More")
        #expect(en("Telefonens röst") == "The phone's voice")
    }
}
