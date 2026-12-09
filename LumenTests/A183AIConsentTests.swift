import Foundation
import Testing
@testable import Lumen

/// A183 (D299, App Store 5.1.2(i)): a saved yes or no to sending content to third-party AI (Anthropic, ElevenLabs)
/// outside the listening modes, and a block before every such call. Without a yes nothing is sent, and what the
/// phone can do by itself still works: its own voice reads, its own model writes. Pretend HTTP, the mock cloud and a
/// pretend model only; 0 ElevenLabs, no model calls (D180).
enum A183 {
    /// A pretend model on the phone.
    @MainActor final class Phone: OnDeviceModel {
        var reply = ""
        var available = true
        func isAvailable(for language: String) -> Bool { available }
        func respond(to prompt: String, instructions: String) async throws -> String { reply }
    }

    /// What the block asked, and what it is answered.
    @MainActor final class Asked {
        var uses: [AIConsent.Use] = []
        var flags: [Bool] = []
        var answers: [Bool] = []
        var count: Int { uses.count + flags.count }
        func next() -> Bool { answers.isEmpty ? false : answers.removeFirst() }
    }
}

@MainActor
@Suite struct A183AIConsentTests {
    private func defaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: "a183-\(UUID().uuidString)"))
    }

    // MARK: The saved answer

    @Test func theAnswerIsSavedAndCanBeChanged() throws {
        let defaults = try defaults()
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        let consent = AIConsent(defaults: defaults, isRequired: true, now: { t0 })
        #expect(consent.answer == nil && !consent.allows, "not asked yet: nothing may be sent")
        consent.set(.yes)
        #expect(consent.answer == .yes && consent.allows && consent.answeredAt == t0)
        let again = AIConsent(defaults: defaults, isRequired: true)
        #expect(again.answer == .yes && again.allows && again.answeredAt == t0, "saved: there after the app was closed")
        #expect(again.isGranted && !again.wouldAsk)
        again.revoke() // taken back in Inställningar
        #expect(!again.allows && !again.isGranted && again.wouldAsk && AIConsent(defaults: defaults, isRequired: true).answer == .no)
        again.grant()
        #expect(again.answer == .yes)
    }

    /// Until the sheet is in the app (A184) the block is off, so nothing that works today stops working.
    @Test func whereItIsNotRequiredEverythingIsAllowedAndNothingIsAsked() async throws {
        let consent = AIConsent(defaults: try defaults(), isRequired: false)
        let asked = A183.Asked()
        consent.asker = { use in asked.uses.append(use); return false }
        #expect(consent.allows)
        #expect(await consent.permits(.write) && asked.count == 0)
    }

    @Test func theQuestionIsPutOnceAndItsAnswerIsSaved() async throws {
        let defaults = try defaults()
        let consent = AIConsent(defaults: defaults, isRequired: true)
        #expect(await consent.permits(.write) == false, "no sheet to ask with: not sent")
        let asked = A183.Asked()
        consent.asker = { use in asked.uses.append(use); return true }
        #expect(await consent.permits(.voice, asks: false) == false && asked.uses.isEmpty, "work in the background never asks")
        #expect(await consent.permits(.newExam))
        #expect(asked.uses == [.newExam] && consent.answer == .yes)
        #expect(await consent.permits(.write) && asked.uses.count == 1, "a yes is not asked for again")
        #expect(AIConsent(defaults: defaults, isRequired: true).allows)
    }

    @Test func inteNuIsSavedAndTheNextTryAsksAgain() async throws {
        let consent = AIConsent(defaults: try defaults(), isRequired: true)
        let asked = A183.Asked()
        asked.answers = [false, true]
        consent.asker = { use in asked.uses.append(use); return asked.next() }
        #expect(await consent.permits(.summarize) == false && consent.answer == .no)
        #expect(await consent.permits(.summarize) && consent.answer == .yes && asked.uses.count == 2)
    }

    // MARK: Skriv åt mig, Sammanfatta, Komprimera (Anthropic)

    private let config = BackendConfig(projectURL: URL(string: "https://example.supabase.co")!, publishableKey: "pk")

    private func auth(_ http: FakeHTTP) -> SupabaseAuth {
        let t0 = Date(timeIntervalSince1970: 1_700_000_000)
        let valid = SupabaseSession(accessToken: "jwt", refreshToken: "r1", expiresAt: t0.addingTimeInterval(3600))
        return SupabaseAuth(config: config, store: InMemorySessionStore(valid), http: http, now: { t0 })
    }

    private func no() throws -> AIConsent {
        let consent = AIConsent(defaults: try defaults(), isRequired: true)
        consent.set(.no)
        return consent
    }

    @Test func withoutAYesNoTextActionIsSentAndThePhonesModelDoesTheWork() async throws {
        let http = FakeHTTP([])
        let texts = TextShortenClient(config: config, auth: auth(http), http: http)
        texts.consent = try no()
        #expect(await texts.write(about: "glosor vecka 12") == .failure(.notAllowed))
        #expect(await texts.summarize(A163CompressTests.long) == .failure(.notAllowed))
        #expect(await texts.shorten(A163CompressTests.long) == .failure(.notAllowed))
        #expect(http.requests.isEmpty, "nothing left the phone")

        // The whole way: the phone's own model writes, with its line, and the server is never asked.
        let phone = A183.Phone()
        phone.reply = "Glosor vecka 12: hund heter dog, katt heter cat."
        let writer = SayWriter(server: texts, phone: phone, crisis: A175.crisis, language: { "sv" })
        #expect(await writer.write(about: "glosor vecka 12") == .wrote("Glosor vecka 12: hund heter dog, katt heter cat."))
        #expect(writer.note == SayPhoneWriterText.written && http.requests.isEmpty)

        // Without a model on the phone the line says what is missing, not that something broke.
        phone.available = false
        #expect(await writer.write(about: "glosor vecka 12") == .failed(AIConsentText.needsYes))
        #expect(await writer.summarize(A163CompressTests.long) == .failed(AIConsentText.needsYes))
        let compressor = SayCompressor(server: texts, phone: phone, language: { "sv" })
        #expect(await compressor.shorten(A163CompressTests.long) == .failed(AIConsentText.needsYes))
        #expect(http.requests.isEmpty)
    }

    @Test func withAYesTheTextActionGoesToTheServerAsBefore() async throws {
        let http = FakeHTTP([.init(status: 200, body: #"{"text":"Kort text."}"#)])
        let texts = TextShortenClient(config: config, auth: auth(http), http: http)
        let consent = AIConsent(defaults: try defaults(), isRequired: true)
        consent.set(.yes)
        texts.consent = consent
        #expect(await texts.write(about: "glosor") == .success("Kort text."))
        #expect(http.requests.count == 1)
    }

    // MARK: Nytt prov (Anthropic)

    @Test func withoutAYesNoMaterialIsSentToMakeAnExam() async throws {
        let http = FakeHTTP([])
        let maker = DrillClient(config: config, auth: auth(http), http: http)
        maker.consent = try no()
        let material = DrillMaterial(text: "Fotosyntes: växter gör socker av ljus, vatten och koldioxid.")
        let summary = DrillSummary(subject: "Biologi", grade: "åk 8", covers: "Fotosyntes")
        let refused = DrillMakingError.refused(AIConsentText.needsYes)
        await #expect(throws: refused) { _ = try await maker.make(material, subject: nil, grade: nil, correction: nil, questions: 5, longWords: 90) }
        await #expect(throws: refused) { _ = try await maker.readText(material, subject: nil, grade: nil, title: nil) }
        await #expect(throws: refused) { _ = try await maker.answer("Vad är fotosyntes?", summary: summary, notes: "", longWords: 90) }
        await #expect(throws: refused) {
            _ = try await maker.answers(for: [DrillItem(question: "Vad är fotosyntes?", short: "", long: "")], summary: summary, notes: "", longWords: 90)
        }
        #expect(http.requests.isEmpty, "nothing left the phone")

        // With a yes the question goes out (the pretend server has no answer, which is another error).
        let yes = AIConsent(defaults: try defaults(), isRequired: true)
        yes.set(.yes)
        maker.consent = yes
        _ = try? await maker.make(material, subject: nil, grade: nil, correction: nil, questions: 5, longWords: 90)
        #expect(http.requests.count == 1)
    }

    // MARK: A text's sound (ElevenLabs)

    typealias MockCloud = A79A81RepetitionTests.MockCloud

    private func soundRig() throws -> (CloudDrillAudio, DrillStore, Drill, MockCloud, DeviceVoiceDrillAudio) {
        let folder = try A79A81RepetitionTests.folder("a183")
        let store = DrillStore(url: folder.appendingPathComponent("drills.json"))
        let cloud = MockCloud()
        let audio = CloudDrillAudio(cloud: cloud, store: store, folder: folder, pollInterval: .milliseconds(1), maxPolls: 3)
        let voice = DeviceVoiceDrillAudio(folder: folder.appendingPathComponent("phone"), language: "sv-SE", makesSound: false)
        audio.phoneVoice = { _ in voice }
        let drill = A79A81RepetitionTests.bio(2) // new: the server has never seen it
        store.save(drill)
        for item in drill.items {
            for text in [item.question, item.short, item.long] {
                try WAVWriter.write(samples: [Int16](repeating: 0, count: 1_600), sampleRate: 16_000, to: voice.url(text: text))
            }
        }
        return (audio, store, drill, cloud, voice)
    }

    @Test func withoutAYesATextIsNotSentForItsSoundAndThePhonesVoiceReads() async throws {
        let (audio, store, drill, cloud, voice) = try soundRig()
        let asked = A183.Asked()
        audio.mayUseVoiceService = { asks in asked.flags.append(asks); return false }
        await audio.prepare(drill) // in the background: after it was made, at the app's start
        #expect(cloud.saves.isEmpty && cloud.statusCalls == 0, "nothing left the phone")
        #expect(asked.flags == [false], "and nothing was asked in the background")
        let after = try #require(store.drill(drill.id))
        #expect(after.serverID == nil)
        #expect(audio.problem(for: after) == CloudDrillAudio.phoneLine, "the phone's own voice reads")
        #expect(audio.track(for: after, at: 0)?.question == voice.url(text: drill.items[0].question))
        #expect(audio.tracks(for: after)?.count == 2)
    }

    @Test func spelaAsksAndANoKeepsTheTextOnThePhone() async throws {
        let (audio, store, drill, cloud, _) = try soundRig()
        var waiting = drill
        waiting.audioStarted = false // a text that waits for Spela or Starta prov
        store.save(waiting)
        let asked = A183.Asked()
        audio.mayUseVoiceService = { asks in asked.flags.append(asks); return false }
        #expect(await audio.startAudio(waiting), "Spela goes on: the phone reads")
        #expect(asked.flags == [true], "the user pressed: the question may be put")
        #expect(cloud.saves.isEmpty && cloud.statusCalls == 0)
        #expect(audio.problem(for: try #require(store.drill(drill.id))) == CloudDrillAudio.phoneLine)
    }

    @Test func withAYesTheTextIsSentAsBefore() async throws {
        let (audio, store, drill, cloud, _) = try soundRig()
        audio.mayUseVoiceService = { _ in true }
        await audio.prepare(drill)
        #expect(cloud.saves.count == 1 && store.drill(drill.id)?.serverID != nil)
    }

    /// What is already with the server is followed and downloaded as before: nothing new is sent for that.
    @Test func soundThatIsAlreadyOnItsWayIsStillFetchedWithoutAYes() async throws {
        let (audio, store, drill, cloud, _) = try soundRig()
        audio.mayUseVoiceService = { _ in true }
        await audio.prepare(drill)
        let saved = try #require(store.drill(drill.id))
        let calls = cloud.statusCalls
        audio.mayUseVoiceService = { _ in false } // the yes was taken back
        await audio.prepare(saved)
        #expect(cloud.saves.count == 1 && cloud.statusCalls > calls, "followed, not sent again")
    }

    @Test func theWordsAreThere() {
        #expect(AIConsentText.needsYes == "Det här görs av en AI-tjänst och behöver ditt ja. Slå på det i Inställningar › Integritet och samtycke. Du kan spela in själv och bifoga video utan det.")
    }
}
