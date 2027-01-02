import Foundation
import Observation
import Testing
@testable import Lumen

/// The corrections after Toby's full run and Fable's accessibility audit of 1.1 (D374, 2026-12-31).
@MainActor
@Suite struct D374FindingsTests {
    private func english(_ key: String) -> String {
        AppLanguage.en.bundle.localizedString(forKey: key, value: "(missing)", table: nil)
    }

    // MARK: Dela when the network comes back

    private func model(_ store: DrillStore, _ audio: CloudDrillAudio, _ cloud: any DrillCloudSyncing) throws -> RepetitionModel {
        let session = RepetitionSession(inputs: [], makeSource: { A78RepetitionTests.MockSource() },
                                        makeTimer: { A78RepetitionTests.MockTimer() },
                                        defaults: try #require(UserDefaults(suiteName: "d374-\(UUID())")),
                                        activatesAudioSession: false)
        return RepetitionModel(store: store, session: session, maker: MockDrillMaker(), audio: audio,
                               sharing: DrillShareClient(cloud: cloud), remote: RemoteCommandHub(), cloud: cloud)
    }

    /// Waits for the change itself, however slow the machine is (the test's time limit ends it if it never comes).
    private func wait(_ model: RepetitionModel, offline: Bool) async {
        for await now in Observations({ model.isOffline }) where now == offline { return }
    }

    /// An exam that is played and saved, as it is on the phone before the network goes.
    private func examWithSound(_ folder: URL) throws -> Drill {
        var drill = A79A81RepetitionTests.bio(2)
        drill.serverID = "old-srv"
        for i in drill.items.indices {
            drill.items[i].serverID = "old-\(i)"
            drill.items[i].questionAudio = "q\(i).mp3"
            drill.items[i].longAudio = "l\(i).mp3"
            try Data([1]).write(to: folder.appendingPathComponent("q\(i).mp3"))
            try Data([1]).write(to: folder.appendingPathComponent("l\(i).mp3"))
        }
        return drill
    }

    /// The same run of the app: the network goes and comes back. What greys Dela (`isOffline`, the sound) is as before.
    @Test(.timeLimit(.minutes(1))) func shareOpensAgainWhenTheNetworkComesBackWithoutARestart() async throws {
        let folder = try A79A81RepetitionTests.folder("d374a")
        let store = DrillStore(url: folder.appendingPathComponent("drills.json"))
        let cloud = HeldListCloud()
        let audio = CloudDrillAudio(cloud: cloud, store: store, folder: folder, pollInterval: .milliseconds(1), maxPolls: 5)
        let drill = try examWithSound(folder)
        store.save(drill)
        let model = try model(store, audio, cloud)
        let (changes, network) = AsyncStream.makeStream(of: Bool.self)
        model.watchNetwork(changes)

        network.yield(false)
        await wait(model, offline: true)
        #expect(model.isOffline && model.isAudioReady(drill))
        network.yield(true)
        await wait(model, offline: false)
        #expect(!model.isOffline && model.isAudioReady(drill) && DrillShareGate.isOffered(drill), "Dela can be pressed")

        // The list from the server is still on its way (it never answers here): the next change is seen all the same.
        network.yield(false)
        await wait(model, offline: true)
        #expect(model.isOffline, "a slow answer does not hold back that the network is gone")
        network.finish()
    }

    /// What made the test above red on `next` (53170004088): the model already listened to the phone's own network, and
    /// its "online" could come after the test's "offline". A new stream takes the old one's place.
    @Test(.timeLimit(.minutes(1))) func aNewNetworkStreamReplacesTheOldOne() async throws {
        let folder = try A79A81RepetitionTests.folder("d374c")
        let store = DrillStore(url: folder.appendingPathComponent("drills.json"))
        let cloud = HeldListCloud()
        let model = try model(store, CloudDrillAudio(cloud: cloud, store: store, folder: folder, pollInterval: .milliseconds(1), maxPolls: 5), cloud)
        let (old, oldNetwork) = AsyncStream.makeStream(of: Bool.self)
        let (ended, end) = AsyncStream.makeStream(of: Void.self)
        oldNetwork.onTermination = { _ in end.finish() }
        oldNetwork.yield(true)
        model.watchNetwork(old)
        let (changes, network) = AsyncStream.makeStream(of: Bool.self)
        model.watchNetwork(changes)
        network.yield(false)

        for await _ in ended {} // nobody listens to the old stream any more
        await wait(model, offline: true)
        #expect(model.isOffline)
        guard case .terminated = oldNetwork.yield(true) else { Issue.record("the old stream is still open"); return }
        network.finish()
    }

    /// A list that does not answer while the test runs.
    @MainActor final class HeldListCloud: DrillCloudSyncing {
        func save(_ drill: Drill) async throws(DrillCloudError) -> DrillCloudView { throw .offline("test") }
        func status(id: String) async throws(DrillCloudError) -> DrillCloudView { throw .offline("test") }
        func list() async throws(DrillCloudError) -> [DrillCloudListEntry] {
            try? await Task.sleep(for: .seconds(10))
            return []
        }
        func delete(id: String) async throws(DrillCloudError) {}
        func share(id: String) async throws(DrillCloudError) -> DrillShareLink { throw .offline("test") }
        func importShared(code: String) async throws(DrillCloudError) -> DrillCloudView { throw .offline("test") }
        func download(_ url: URL) async throws(DrillCloudError) -> Data { throw .offline("test") }
    }

    /// Toby's case: the app was started again and is a new account (D183), so the exam is saved as new, and every part
    /// gets a new id. The sound on the phone stays with the exam; before, it lost all of it.
    @Test func anExamSavedAgainUnderANewAccountKeepsItsSound() async throws {
        let folder = try A79A81RepetitionTests.folder("d374b")
        let store = DrillStore(url: folder.appendingPathComponent("drills.json"))
        let cloud = NewAccountCloud()
        let audio = CloudDrillAudio(cloud: cloud, store: store, folder: folder, pollInterval: .milliseconds(1), maxPolls: 5)
        let drill = try examWithSound(folder)
        store.save(drill)
        await audio.prepare(drill)

        let saved = try #require(store.drill(drill.id))
        #expect(saved.serverID == "new-srv" && saved.items.map(\.serverID) == ["new-0", "new-1"])
        #expect(saved.items.map(\.longAudio) == ["l0.mp3", "l1.mp3"])
        #expect(saved.items.map(\.id) == drill.items.map(\.id), "the same questions, so progress and cards stay")
        #expect(audio.progress(for: saved).ready == 4)
    }

    /// Another text in the same place does not get the old sound.
    @Test func aChangedTextDoesNotKeepTheOldSound() {
        var local = A79A81RepetitionTests.bio(2)
        for i in local.items.indices { local.items[i].serverID = "old-\(i)"; local.items[i].longAudio = "l\(i).mp3" }
        var view = NewAccountCloud.view(local)
        view.items[1].long = "Något annat."
        let merged = Drill.from(view, merging: local)
        #expect(merged.items.map(\.longAudio) == ["l0.mp3", nil])
    }

    @MainActor final class NewAccountCloud: DrillCloudSyncing {
        static func view(_ drill: Drill) -> DrillCloudView {
            let waiting = T24FindingsTests.file("pending")
            var view = DrillCloudView(drill: .init(id: "new-srv", title: "Bio", subject: "Biologi", grade: "åk 8", covers: "",
                                                   long_words: 90, shared_from: nil),
                                      items: drill.items.enumerated().map { i, item in
                                          .init(id: "new-\(i)", position: i, question: item.question, short: item.short,
                                                long: item.long, audio: .init(question: waiting, long: waiting))
                                      },
                                      audio: .init(done: 0, total: drill.items.count * 2, failed: 0))
            view.drill.audio_started = false // A107: saving makes no sound
            return view
        }
        func save(_ drill: Drill) async throws(DrillCloudError) -> DrillCloudView { Self.view(drill) }
        func status(id: String) async throws(DrillCloudError) -> DrillCloudView {
            throw .refused(status: 404, code: "not_found", message: "Provet finns inte")
        }
        func list() async throws(DrillCloudError) -> [DrillCloudListEntry] { [] }
        func delete(id: String) async throws(DrillCloudError) {}
        func share(id: String) async throws(DrillCloudError) -> DrillShareLink { throw .offline("test") }
        func importShared(code: String) async throws(DrillCloudError) -> DrillCloudView { throw .offline("test") }
        func download(_ url: URL) async throws(DrillCloudError) -> Data { Data([1]) }
    }

    // MARK: Swedish words on the English pages

    /// "Vad kan EarMind?": every heading, permission and name has an English. What is said in quotes stays Swedish.
    @Test func whatEarMindCanDoHasEnglishNames() throws {
        for group in LumenCapability.Group.allCases { #expect(english(group.rawValue) != "(missing)", "\(group.rawValue)") }
        #expect(english("Plugg") == "Study" && english("Vardag") == "Everyday")
        for permission in LumenCapability.Permission.allCases {
            #expect(permission.title == permission.rawValue && english(permission.rawValue) != "(missing)", "\(permission.rawValue)")
        }
        let list = try #require(CapabilityList.load())
        for item in list.capabilities {
            #expect(CapabilityList.title(item) == item.name, "the screen's Swedish is the list's own: \(item.id)")
            #expect(english(item.name) != "(missing)", "\(item.id)")
            #expect(CapabilityList.say(item) == CapabilityList.spoken(item.say), "\(item.id)")
            if !item.say.hasPrefix("Lumen,") { #expect(english(item.say) != "(missing)", "\(item.id)") }
        }
    }

    @Test func theExamsLineOnListeningFollowsTheLanguage() {
        #expect(ListeningScreen.provLine("Fre 20 nov", language: .sv) == "Provläge, fre 20 nov")
        #expect(ListeningScreen.provLine("Fri, Nov 20", language: .en) == "Quiz mode, Fri, Nov 20")
    }

    /// The server writes these in Swedish only; the app has the numbers and says them itself.
    @Test func howReadyIsSaidInTheAppsLanguage() {
        let counted = StudyPlanAPI.Readiness(readyPct: 68, practiced: 7, total: 12, weakest: nil, explain: "serverns rad")
        #expect(ReadinessView.explain(counted) == "Räknat på 12 begrepp, 7 övade. Ett begrepp räknas fullt när du har haft rätt tre gånger i rad.")
        #expect(ReadinessView.explain(.init(readyPct: nil, practiced: nil, total: nil, weakest: nil, explain: "serverns rad")) == "serverns rad")
        for why in ["inte övat än", "fel senast", "dags att repetera", "sitter", "rätt, men behöver fler gånger"] {
            let shown = ReadinessView.reason(why)
            #expect(shown.lowercased() == why && english(shown) != "(missing)", "\(why)")
        }
    }
}
