import Foundation
import Testing
@testable import Lumen

/// D353: Oscar's findings 1, 2, 4, 5 and 6 on D340/D341. Pretend inbox folders, a pretend voice and a clock moved
/// by hand; no sound, no model, 0 ElevenLabs (D180, D323).
@MainActor
struct D353OscarFixesTests {
    private func inbox(_ name: String) throws -> ShareInbox {
        ShareInbox(root: try A79A81RepetitionTests.folder(name).appendingPathComponent("ShareInbox", isDirectory: true))
    }

    private func makeModel(inbox: ShareInbox? = nil, defaults: UserDefaults? = nil) throws -> (RepetitionModel, UserDefaults) {
        let folder = try A79A81RepetitionTests.folder("d353m")
        let fresh = try #require(UserDefaults(suiteName: "d353-\(UUID())"))
        let defaults = defaults ?? fresh
        let source = A78RepetitionTests.MockSource()
        let timer = A78RepetitionTests.MockTimer()
        let session = RepetitionSession(inputs: [], makeSource: { source }, makeTimer: { timer }, defaults: defaults,
                                        activatesAudioSession: false)
        let model = RepetitionModel(store: DrillStore(url: folder.appendingPathComponent("drills.json")), session: session,
                                    maker: MockDrillMaker(), audio: DeviceVoiceDrillAudio(folder: folder, makesSound: false),
                                    sharing: A79A81RepetitionTests.MockSharing(), remote: RemoteCommandHub(), defaults: defaults)
        model.shareInbox = inbox
        return (model, defaults)
    }

    /// A folder as the extension leaves it, dated `made`; `material` nil: it stopped before `item.json`.
    private func leave(_ material: SharedMaterial?, id: UUID = UUID(), in inbox: ShareInbox, made: Date) throws -> URL {
        let folder = inbox.root.appendingPathComponent((material?.id ?? id).uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("x".utf8).write(to: folder.appendingPathComponent("page-0.jpg"))
        if let material { #expect(inbox.commit(material, in: folder)) }
        try FileManager.default.setAttributes([.modificationDate: made], ofItemAtPath: folder.path)
        return folder
    }

    private func exists(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }

    // MARK: Finding 1: the inbox is swept

    @Test func lookingForASharePutsAwayWhatNobodyTookAndHalfShares() throws {
        let box = try inbox("d353a")
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let old = try leave(SharedMaterial(date: now - 25 * 3600, text: "Gammal text."), in: box, made: now - 25 * 3600)
        let halfOld = try leave(nil, in: box, made: now - 2 * 3600)
        let halfNew = try leave(nil, in: box, made: now - 10 * 60)
        let (model, _) = try makeModel(inbox: box)
        model.clock = { now }
        model.lookForShared()
        #expect(!exists(old), "a share nobody took in 24 h")
        #expect(!exists(halfOld), "a half share older than an hour")
        #expect(exists(halfNew), "the extension may still be copying it")
        #expect(model.sharedWaits == nil)
    }

    @Test func aFreshShareIsKeptAndWaits() throws {
        let box = try inbox("d353b")
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let material = SharedMaterial(date: now - 3600, text: "Ny text.")
        let fresh = try leave(material, in: box, made: now - 3600)
        let (model, _) = try makeModel(inbox: box)
        model.clock = { now }
        model.lookForShared()
        #expect(exists(fresh))
        #expect(model.sharedWaits == material.id)
        model.clock = { now + 24 * 3600 }
        model.lookForShared()
        #expect(!exists(fresh) && model.sharedWaits == nil)
    }

    /// Toby's T80: the log says what the app saw, so a test can tell the reading from the field's taking.
    @Test func theLookCountsFinishedHalfAndUnreadableShares() throws {
        let box = try inbox("d353d")
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        _ = try leave(SharedMaterial(date: now, text: "Ny."), in: box, made: now)
        _ = try leave(nil, in: box, made: now)
        let broken = try leave(nil, in: box, made: now)
        try Data("inte json".utf8).write(to: broken.appendingPathComponent(ShareInbox.itemName))
        let look = box.look(now: now)
        #expect(look.folders == 3 && look.finished == 1 && look.unreadable.count == 1 && look.tooOld == 0)
        #expect(look.newestAge == 0)
        #expect(box.look(now: now + 25 * 3600).tooOld == 1)
    }

    /// Toby's T80: the extension opens a folder with `begin()` and its reader makes the material with an id of its
    /// own. The share is still found and taken.
    @Test func aShareWhoseMaterialHadItsOwnIdIsFoundAndTaken() throws {
        let box = try inbox("d353e")
        let folder = try box.begin()
        let material = SharedMaterial(text: "Fotosyntesen gör socker av ljus.")
        #expect(material.id.uuidString != folder.lastPathComponent)
        #expect(box.commit(material, in: folder))
        let (model, _) = try makeModel(inbox: box)
        model.lookForShared()
        #expect(model.sharedWaits?.uuidString == folder.lastPathComponent)
        #expect(model.takeShared()?.text == "Fotosyntesen gör socker av ljus.")
        #expect(((try? FileManager.default.contentsOfDirectory(atPath: box.root.path)) ?? []).isEmpty)
    }

    // MARK: Finding 2: the share sheet does not open the app

    @Test func theShareSheetDoesNotBringTheAppUpByItself() {
        #expect(ShareInbox.opensApp == false, "D351 (3): not before Aron has tried it on his phone")
    }

    // MARK: Finding 4: a replaced text is kept as unplayed

    @Test func aReplacedTextIsKeptAsUnplayedAndSurvivesARestart() throws {
        let (model, defaults) = try makeModel()
        model.keepUnplayed("Fotosyntesen gör socker av ljus.")
        model.keepUnplayed("   ")
        #expect(model.unplayedTexts.map(\.text) == ["Fotosyntesen gör socker av ljus."])
        let (again, _) = try makeModel(defaults: defaults)
        again.loadUnplayed()
        #expect(again.unplayedTexts.map(\.text) == ["Fotosyntesen gör socker av ljus."])
    }

    @Test func theSameTextIsKeptOnceAndAtMostFive() throws {
        let (model, _) = try makeModel()
        for n in 1...7 { model.keepUnplayed("Text nummer \(n).") }
        model.keepUnplayed("Text  nummer 5.")
        #expect(model.unplayedTexts.count == RepetitionModel.unplayedKept)
        #expect(model.unplayedTexts.map(\.text) == ["Text  nummer 5.", "Text nummer 7.", "Text nummer 6.", "Text nummer 4.",
                                                    "Text nummer 3."])
    }

    @Test func aPlayedOrRemovedTextIsNoLongerUnplayed() throws {
        let (model, defaults) = try makeModel()
        model.keepUnplayed("Första.")
        model.keepUnplayed("Andra.")
        model.unplayedWasPlayed("Första.")
        #expect(model.unplayedTexts.map(\.text) == ["Andra."])
        model.forgetUnplayed(try #require(model.unplayedTexts.first).id)
        #expect(model.unplayedTexts.isEmpty)
        #expect(defaults.data(forKey: RepetitionModel.unplayedKey) == nil)
    }

    // MARK: Finding 5: Radera konto

    @Test func deletingTheAccountForgetsTheShareAndTheUnplayedTexts() throws {
        let box = try inbox("d353c")
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        _ = try leave(SharedMaterial(date: now, text: "Delad."), in: box, made: now)
        let (model, defaults) = try makeModel(inbox: box)
        model.clock = { now }
        model.lookForShared()
        model.keepUnplayed("Ospelad.")
        #expect(model.sharedWaits != nil && !model.unplayedTexts.isEmpty)
        model.accountWiped()
        #expect(model.sharedWaits == nil && model.unplayedTexts.isEmpty)
        #expect(defaults.data(forKey: RepetitionModel.unplayedKey) == nil)
    }

    /// D364: deleting the account also forgets where the flashcards stand (N6), in memory and in the file.
    @Test func deletingTheAccountForgetsTheFlashcards() throws {
        let (model, _) = try makeModel()
        let exam = Drill(title: "Biologi", summary: DrillSummary(subject: "Biologi", grade: "åk 8", covers: "Celler"),
                         items: (1...3).map { DrillItem(question: "Fråga \($0)?", short: "Kort \($0).", long: "Kort \($0).") })
        var deck = model.flashcards.deck(for: exam)
        deck.turn()
        deck.mark(known: false)
        model.flashcards.keep(deck, for: exam.id)
        #expect(model.flashcards.progress(for: exam.id) != nil)
        model.accountWiped()
        #expect(model.flashcards.progress(for: exam.id) == nil, "entry(for:) counts the cards of any exam, so progress is what tells")
        let reopened = FlashcardStore(file: model.store.flashcardsURL) // Oscar D364: the file too, not only memory
        #expect(reopened.progress(for: exam.id) == nil)
    }

    /// Oscar N6 (1): an exam that leaves the phone another way (another phone, the server, the quota) takes its
    /// flashcards with it, as Radera prov does.
    @Test func anExamRemovedLocallyForgetsItsFlashcards() throws {
        let (model, _) = try makeModel()
        let exam = Drill(title: "Kemi", summary: DrillSummary(subject: "Kemi", grade: "åk 9", covers: "Syror"),
                         items: (1...2).map { DrillItem(question: "Fråga \($0)?", short: "Kort \($0).", long: "Kort \($0).") })
        model.store.save(exam)
        var deck = model.flashcards.deck(for: exam)
        deck.turn()
        deck.mark(known: true)
        model.flashcards.keep(deck, for: exam.id)
        #expect(model.flashcards.progress(for: exam.id) != nil)
        model.removeLocally(exam.id)
        #expect(model.store.drill(exam.id) == nil)
        #expect(model.flashcards.progress(for: exam.id) == nil)
        #expect(FlashcardStore(file: model.store.flashcardsURL).progress(for: exam.id) == nil)
    }

    // MARK: Finding 6: a line in the ear after 20 s

    @Test func theSlowLineIsOnlySaidWhenTheTakeOverIsNotNear() {
        #expect(!NoSoundText.saysSlow(waited: 19, limit: 40))
        #expect(NoSoundText.saysSlow(waited: 20, limit: 40))
        #expect(NoSoundText.saysSlow(waited: 20, limit: 25))
        #expect(!NoSoundText.saysSlow(waited: 20, limit: 24), "the phone's voice comes within seconds anyway")
        #expect(!NoSoundText.saysSlow(waited: 30, limit: 20))
    }

    @Test func theLineHasKellysWordsWithoutDots() {
        #expect(NoSoundText.slowLine == "Det tar lite längre tid." || NoSoundText.slowLine == "This is taking a little longer.")
        #expect(!NoSoundText.slowLine.contains("…"))
    }

    @Test func thePrivacyWordsDoNotSayASharedLinkStaysOnThePhone() {
        let words = AIDisclosureText.sharedToEarMind
        #expect(!words.contains("lämnar inte telefonen") && !words.contains("stannar på telefonen"))
    }

    @Test func aLongPartWithoutSoundGetsOneLineInTheEarAfterTwentySeconds() async throws {
        let stage = try D340NoSoundTests.Stage()
        let long = String(repeating: "Växterna tar upp ljus och vatten och gör socker av det. ", count: 16) // ~900 characters
        var drill = Drill.text(title: "Lång", summary: DrillSummary(subject: "", grade: "", covers: ""),
                               parts: ["Växter gör socker.", long].map { DrillItem.textPart($0, part: .para) })
        drill.said = true
        drill.serverID = "srv-1"
        drill.audioStarted = nil
        stage.store.save(drill)
        stage.audio.sounds = [0]
        await stage.model.read(drill)
        let reader = try #require(stage.session.reader)
        stage.source.last.finish()
        #expect(reader.phase == .waitingForAudio && reader.sentenceIndex == 1)
        stage.pass(19)
        #expect(stage.spoken.said.isEmpty)
        stage.pass(2)
        #expect(stage.spoken.said == [NoSoundText.slowLine])
        stage.pass(4)
        #expect(stage.spoken.said == [NoSoundText.slowLine], "once per text")
        #expect(stage.audio.takeOvers.isEmpty, "the phone's voice is still waited for on a long part")
        stage.model.end()
    }

    @Test func aShortPartGetsNoSlowLineBecauseThePhoneTakesOverAtOnce() async throws {
        let stage = try D340NoSoundTests.Stage()
        _ = try await stage.standingAtTheSecondPart()
        stage.pass(21)
        for _ in 0..<200 where stage.audio.takeOvers.isEmpty { try? await Task.sleep(for: .milliseconds(5)) }
        #expect(stage.audio.takeOvers == [1])
        #expect(stage.spoken.said.isEmpty)
        stage.model.end()
    }
}
