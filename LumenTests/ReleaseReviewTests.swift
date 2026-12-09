import Foundation
import Testing
@testable import Lumen

/// The release review of the core (Deangelo 2026-12-09, D313): no line meant for us reaches the user, and the
/// phone's own model takes over when the server's model has no key. Pretend HTTP and a pretend model only;
/// 0 ElevenLabs, no model calls (D180).
@MainActor
@Suite struct ReleaseReviewTests {
    // MARK: What is saved on the phone cannot be read

    /// A file that cannot be read used to say "Could not read memories: The data couldn't be read because it isn't
    /// in the correct format." under the list, in English and with the system's own words. It says one line a
    /// person can read, in the app's language; the system's words go to the log.
    @Test func aFileThatCannotBeReadSaysALineForAPerson() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("review-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for name in [MemoryStore.fileName, HistoryStore.fileName, NotesStore.fileName, CommandStore.fileName, PrepStore.fileName, GoalsStore.fileName] {
            try Data("{ not json".utf8).write(to: folder.appendingPathComponent(name))
        }
        let lines = [MemoryStore(directory: folder).lastError, HistoryStore(directory: folder).lastError,
                     NotesStore(directory: folder).lastError, CommandStore(directory: folder).lastError,
                     PrepStore(directory: folder).lastError, GoalsStore(directory: folder).lastError]
        for line in lines {
            #expect(line == StoredDataText.unreadable, "\(line ?? "nil")")
        }
        #expect(StoredDataText.unreadable == "Det som var sparat här gick inte att läsa.")
        #expect(StoredDataText.unsaved == "Det gick inte att spara. Försök igen.")
        for text in [StoredDataText.unreadable, StoredDataText.unsaved] {
            #expect(!text.contains("Could not") && !text.contains("JSON") && !text.contains("error"))
        }
    }

    // MARK: Skriv åt mig and Sammanfatta while the server's model has no key (D286)

    private let config = BackendConfig(projectURL: URL(string: "https://example.supabase.co")!, publishableKey: "pk")

    private func texts(_ http: FakeHTTP) -> TextShortenClient {
        let t0 = Date(timeIntervalSince1970: 1_700_000_000)
        let valid = SupabaseSession(accessToken: "jwt", refreshToken: "r1", expiresAt: t0.addingTimeInterval(3600))
        let auth = SupabaseAuth(config: config, store: InMemorySessionStore(valid), http: http, now: { t0 })
        return TextShortenClient(config: config, auth: auth, http: http)
    }

    /// What the server answers today (2026-12-09): 503 `provider_unconfigured`, the model's key is missing.
    private let noKey = #"{"error":{"code":"provider_unconfigured","message":"LLM is not configured","fallback":true}}"#

    @Test func withoutTheServersKeyThePhonesOwnModelWritesAndSummarizes() async {
        let http = FakeHTTP([.init(status: 503, body: noKey), .init(status: 503, body: noKey)])
        let phone = A183.Phone()
        phone.reply = "Glosor vecka 12: hund heter dog, katt heter cat."
        let writer = SayWriter(server: texts(http), phone: phone, crisis: A175.crisis, language: { "sv" })
        #expect(await writer.write(about: "glosor vecka 12") == .wrote("Glosor vecka 12: hund heter dog, katt heter cat."))
        #expect(writer.note == SayPhoneWriterText.written, "the line says who wrote it")
        phone.reply = "Växter gör socker av ljus."
        #expect(await writer.summarize(A163CompressTests.long) == .shortened("Växter gör socker av ljus.", by: .phone))
        #expect(writer.note == SayPhoneWriterText.summarized)
        #expect(http.requests.count == 2, "one question each to the server; nothing is sent for the phone's work")
    }

    /// Most phones have no model of their own. Then the line is one a person understands, and it never shows the
    /// server's code or its English.
    @Test func withoutAModelOnThePhoneTheLinesSayWhatToDo() async {
        let http = FakeHTTP([.init(status: 503, body: noKey), .init(status: 503, body: noKey), .init(status: 503, body: noKey)])
        let phone = A183.Phone()
        phone.available = false
        let client = texts(http)
        let writer = SayWriter(server: client, phone: phone, crisis: A175.crisis, language: { "sv" })
        let written = await writer.write(about: "glosor vecka 12")
        let summarized = await writer.summarize(A163CompressTests.long)
        let shortened = await SayCompressor(server: client, phone: phone, language: { "sv" }).shorten(A163CompressTests.long)
        #expect(written == .failed("Det gick inte att skriva just nu. Försök igen om en stund, eller skriv själv."))
        #expect(summarized == .failed("Det gick inte att sammanfatta just nu. Försök igen om en stund."))
        #expect(shortened == .failed("Det gick inte att komprimera just nu."))
        #expect(http.requests.count == 3)
    }

    // MARK: The start

    /// The writer is made on the way to the first screen. The crisis file (a dozen patterns to compile) is read
    /// the first time the phone's own model is about to write, not before.
    @Test func theCrisisFileIsNotReadUntilItIsNeeded() async {
        let loads = A183.Asked()
        let http = FakeHTTP([.init(status: 200, body: #"{"text":"Kort text."}"#), .init(status: 503, body: noKey), .init(status: 503, body: noKey)])
        let phone = A183.Phone()
        phone.reply = "En text."
        let writer = SayWriter(server: texts(http), phone: phone, crisis: { loads.flags.append(true); return A175.crisis }(), language: { "sv" })
        #expect(loads.flags.isEmpty, "not when the writer is made")
        #expect(await writer.write(about: "glosor") == .wrote("Kort text."))
        #expect(loads.flags.isEmpty, "not while the server writes")
        #expect(await writer.write(about: "glosor") == .wrote("En text."))
        #expect(await writer.write(about: "glosor") == .wrote("En text."))
        #expect(loads.flags.count == 1, "once, when the phone's model writes")
    }

    // MARK: The voice

    /// The line under the voice in Inställningar said "Premium voice unavailable — using Apple's voice (…)" with the
    /// server's code in it. It says what happens, in the app's language.
    // MARK: A file that cannot be taken in (Material and Kursmål)

    /// The page used to show "Could not read the file: …" with the system's words, or "No usable terms found in
    /// that file.", in English.
    @Test func aFileThatCannotBeTakenInGetsALineForAPerson() {
        let lines = [DocumentText.userLine(for: DocumentText.ImportError.noAccess),
                     DocumentText.userLine(for: DocumentText.ImportError.unreadable("NSCocoaErrorDomain 260")),
                     DocumentText.userLine(for: DocumentText.ImportError.empty),
                     DocumentText.userLine(for: CocoaError(.fileReadNoPermission))]
        for line in lines {
            #expect(!line.isEmpty)
            #expect(!line.contains("Could not") && !line.contains("260") && !line.contains("No permission"))
        }
        #expect(Set(lines).count == 3, "three different lines")
        #expect(lines[1] == lines[3], "an error the app does not know reads as a file that could not be read")
        #expect(!DocumentText.noTerms.isEmpty && !DocumentText.noTerms.contains("No usable"))
    }

    @Test func theCardForAStartThatFailedHasNoCode() {
        let problem = LumenProblem.cannotStart
        #expect(!problem.title.isEmpty && !problem.text.isEmpty)
        #expect(!problem.title.contains("HTTP") && !problem.text.contains("audio session"))
        #expect(problem.stopsAnswers)
    }

    @Test func theVoicesLinesAreForAPerson() {
        #expect(VoiceNoticeText.phoneVoiceReads == "Rösten fungerar inte just nu. iPhonens röst läser tills den fungerar igen.")
        #expect(VoiceNoticeText.cannotRead == "Det gick inte att läsa upp svaret.")
    }
}
