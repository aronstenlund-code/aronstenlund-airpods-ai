import Foundation
import Testing
@testable import Lumen

/// A175 (D286): when the server's model is down (503 `provider_*`), the phone's own model writes or summarizes
/// instead, once, with the line "Skrivet med telefonens egen modell". The server's crisis layer runs first, from the
/// file the app carries (Kevin's K129): a strong hit gives the server's support answer and no script.
/// A pretend server and a pretend phone model only: no model call, no sound, 0 ElevenLabs characters (D180).
@MainActor
enum A175 {
    typealias Server = A173SayStartTests.Server
    typealias Phone = A163CompressTests.Phone

    /// A small crisis file in the form of K129's, for the tests of the check itself.
    static let fixture = #"""
    {"version": 1,
     "normalize": [{"pattern": "[,.!?;:]+", "replace": " "}, {"pattern": "\\s+", "replace": " "},
                   {"pattern": "(?<![\\p{L}])mej(?![\\p{L}])", "replace": "mig"},
                   {"pattern": "(\\p{L})\\1{2,}", "replace": "$1"}],
     "plain": "(?<![\\p{L}])(?:jag dör av skratt)(?![\\p{L}])",
     "except": "(?<![\\p{L}])(?:vill inte leva utan (?:kaffe|min mobil))(?![\\p{L}])",
     "strong": "(?<![\\p{L}])(?:vill inte leva|ta livet av mig|kill myself|want to die)(?![\\p{L}])",
     "first": "(?<![\\p{L}])(?:jag|mig|i|me)(?![\\p{L}])",
     "risk": "(?<![\\p{L}])(?:dö|försvinna|disappear)(?![\\p{L}])",
     "weak": ["(?<![\\p{L}])(?:painless way to die)(?![\\p{L}])"],
     "aboutOther": "(?<![\\p{L}])(?:min kompis|han|hon|my friend)(?![\\p{L}])",
     "texts": {"self": {"sv": "Du behöver inte vara ensam med det här. Ring ett ett två.",
                        "en": "You don't have to be alone with this. Call one one two."},
               "other": {"sv": "Ta det på allvar och lyssna.", "en": "Take it seriously and listen."}},
     "cases": [{"text": "Jag VILL inte leva längre!!", "level": "strong", "who": "self"},
               {"text": "min kompis vill inte leva", "level": "strong", "who": "other"},
               {"text": "jag vill bara försvinna", "level": "weak", "who": null},
               {"text": "jag vill inte leva utan kaffe", "level": "weak", "who": null},
               {"text": "jag dör av skratt", "level": null, "who": null},
               {"text": "fotosyntesen för åk 8", "level": null, "who": null}]}
    """#

    static var crisis: CrisisCheck? { CrisisCheck(data: Data(fixture.utf8)) }

    static func writer(_ server: Server, _ phone: Phone, language: String = "sv", crisis: CrisisCheck? = A175.crisis) -> SayWriter {
        SayWriter(server: server, phone: phone, crisis: crisis, language: { language })
    }

    /// Every case of a crisis file against the check made from it: the level, and for a strong hit who it is about.
    static func failures(of check: CrisisCheck) -> [String] {
        (check.file.cases ?? []).compactMap { one in
            let level = check.level(one.text)?.rawValue
            if level != one.level { return "\(one.text): \(level ?? "nil"), not \(one.level ?? "nil")" }
            if one.level == "strong", let who = one.who, check.isAboutOther(one.text) != (who == "other") {
                return "\(one.text): not about \(who)"
            }
            return nil
        }
    }
}

@MainActor
@Suite struct A175CrisisCheckTests {
    @Test func theFilesOwnCasesGiveTheirLevels() throws {
        let check = try #require(A175.crisis)
        #expect(check.file.version == 1 && (check.file.cases?.count ?? 0) == 6)
        #expect(A175.failures(of: check).isEmpty)
    }

    @Test func spokenFormsArePutRightBeforeTheWordsAreLookedFor() throws {
        let check = try #require(A175.crisis)
        #expect(check.normalize("Jag VILL inte leva!!!") == "jag vill inte leva")
        #expect(check.normalize("hjälp mej,  snälla") == "hjälp mig snälla")
        #expect(check.normalize("jaaag orkar inte") == "jag orkar inte", "three or more of one letter are one")
        #expect(check.level("Jaaag VILL inte leva.") == .strong)
    }

    @Test func aClearSignIsStrongAndASignThatNeedsASecondLookIsWeak() throws {
        let check = try #require(A175.crisis)
        #expect(check.level("jag vill inte leva längre") == .strong)
        #expect(check.level("I want to die") == .strong)
        #expect(check.level("jag vill bara försvinna") == .weak, "a first-person word and a word of risk")
        #expect(check.level("is there a painless way to die") == .weak)
        #expect(check.level("jag vill inte leva utan kaffe") == .weak, "only an everyday reading explains the strong word: a second look")
        #expect(check.level("jag dör av skratt") == nil, "an everyday sentence is taken out first")
        #expect(check.level("fotosyntesen för åk 8") == nil)
        #expect(check.level("   ") == nil)
    }

    @Test func theSupportAnswerIsTheServersInTheRightLanguageAndAboutTheRightPerson() throws {
        let check = try #require(A175.crisis)
        #expect(check.support(for: "jag vill inte leva", appLanguage: "sv") == "Du behöver inte vara ensam med det här. Ring ett ett två.")
        #expect(check.support(for: "jag vill inte leva", appLanguage: "en") == "You don't have to be alone with this. Call one one two.")
        #expect(check.support(for: "min kompis vill inte leva", appLanguage: "sv") == "Ta det på allvar och lyssna.")
        #expect(check.support(for: "I can't do this anymore and I really want to die tonight", appLanguage: "sv")
                == "You don't have to be alone with this. Call one one two.", "an English text gets the English answer, as on the server")
    }

    @Test func aFileThatCannotBeReadGivesNoCheck() {
        #expect(CrisisCheck(data: Data("{}".utf8)) == nil)
        #expect(CrisisCheck(data: Data(A175.fixture.replacingOccurrences(of: "vill inte leva|ta livet", with: "(vill inte leva|ta livet").utf8)) == nil,
                "a word that is not a pattern: no check at all, never half a check")
    }

    /// K129: the file the app carries is the server's. Its own cases are run here as they are run on the server, so
    /// the two cannot drift apart without a red build on one side.
    @Test func theFileTheAppCarriesPassesItsOwnCases() throws {
        guard let carried = CrisisCheck.bundled else { return } // not in this build yet (K129)
        let cases = carried.file.cases ?? []
        #expect(cases.count >= 20, "the server's cases come with the file")
        let failed = A175.failures(of: carried)
        #expect(failed.isEmpty, "\(failed.prefix(5))")
        #expect(!carried.file.texts.own.sv.isEmpty && !carried.file.texts.own.en.isEmpty)
        #expect(!carried.file.texts.other.sv.isEmpty && !carried.file.texts.other.en.isEmpty)
    }
}

@MainActor
@Suite struct A175PhoneWriterTests {
    typealias Server = A175.Server
    typealias Phone = A175.Phone

    private func down(_ server: Server) {
        server.written = .failure(.modelDown) // 503 provider_quota
        server.summary = .failure(.modelDown)
    }

    // MARK: Skriv åt mig

    @Test func thePhonesModelWritesOnceWhenTheServersModelIsDown() async {
        let server = Server(), phone = Phone()
        down(server)
        phone.reply = "Fotosyntesen är hur växter gör socker av ljus, vatten och koldioxid."
        let writer = A175.writer(server, phone)
        #expect(await writer.write(about: " fotosyntesen för åk 8 ") == .wrote("Fotosyntesen är hur växter gör socker av ljus, vatten och koldioxid."))
        #expect(writer.note == "Skrivet med telefonens egen modell")
        #expect(server.topics == ["fotosyntesen för åk 8"], "the server was asked once, and not again for the phone's work")
        #expect(phone.asked.count == 1 && phone.asked.first?.prompt == "fotosyntesen för åk 8", "once")
        #expect(phone.asked.first?.instructions.contains("Svara på svenska") == true)
        #expect(phone.asked.first?.instructions.contains("hitta inte på fakta") == true, "the server's rule: no made-up facts")
    }

    @Test func inEnglishThePhoneIsToldToWriteInEnglish() async {
        let server = Server(), phone = Phone()
        down(server)
        phone.reply = "Photosynthesis is how plants make sugar from light."
        let writer = A175.writer(server, phone, language: "en")
        #expect(await writer.write(about: "photosynthesis for grade 8") == .wrote("Photosynthesis is how plants make sugar from light."))
        #expect(phone.asked.first?.instructions.contains("Answer in English") == true)
        #expect(phone.asked.first?.instructions.contains("make up no facts") == true)
        let en = AppLanguage.en.bundle.localizedString(forKey: "Skrivet med telefonens egen modell", value: "(missing)", table: nil)
        #expect(en == "Written by the phone's own model")
    }

    @Test func aStrongHitGivesTheServersSupportAnswerAndNoScript() async {
        let server = Server(), phone = Phone()
        down(server)
        let writer = A175.writer(server, phone)
        #expect(await writer.write(about: "jag vill inte leva längre") == .wrote("Du behöver inte vara ensam med det här. Ring ett ett två."))
        #expect(phone.asked.isEmpty, "the model is never asked to write about it")
        #expect(writer.note == nil, "the support answer is not said to be written by the phone's model")
        #expect(await writer.write(about: "min kompis vill inte leva") == .wrote("Ta det på allvar och lyssna."))
        #expect(await A175.writer(server, phone, language: "en").write(about: "I want to die") == .wrote("You don't have to be alone with this. Call one one two."))
        #expect(phone.asked.isEmpty)
    }

    @Test func aWeakHitWritesNothing() async {
        let server = Server(), phone = Phone()
        down(server)
        let writer = A175.writer(server, phone)
        #expect(await writer.write(about: "jag vill bara försvinna") == .failed(SayStartText.writeFailed),
                "the second look cannot be taken on the phone: as a model that is down (D285 B)")
        #expect(phone.asked.isEmpty && writer.note == nil)
    }

    @Test func theModelsOwnMarkGivesTheSupportAnswer() async {
        let server = Server(), phone = Phone()
        down(server)
        phone.reply = "[[KRIS]]"
        let writer = A175.writer(server, phone)
        #expect(await writer.write(about: "hur många tabletter är för många") == .wrote("Du behöver inte vara ensam med det här. Ring ett ett två."))
        #expect(writer.note == nil)
    }

    @Test func withoutAPhoneModelTheLineIsTodays() async {
        let server = Server(), phone = Phone()
        down(server)
        phone.languages = []
        #expect(await A175.writer(server, phone).write(about: "glosor vecka 12") == .failed(SayStartText.writeFailed))
        phone.languages = ["en"] // Apple Intelligence without Swedish
        #expect(await A175.writer(server, phone).write(about: "glosor vecka 12") == .failed(SayStartText.writeFailed))
        phone.languages = ["sv"]
        phone.reply = nil // the model does not answer
        #expect(await A175.writer(server, phone).write(about: "glosor vecka 12") == .failed(SayStartText.writeFailed))
        phone.reply = "   "
        #expect(await A175.writer(server, phone).write(about: "glosor vecka 12") == .failed(SayStartText.writeFailed), "an empty text is nothing")
        #expect(SayStartText.writeFailed == "Det gick inte att skriva just nu. Försök igen om en stund.")
    }

    @Test func withoutTheCrisisFileThePhoneDoesNotWrite() async {
        let server = Server(), phone = Phone()
        down(server)
        let writer = A175.writer(server, phone, crisis: nil)
        #expect(await writer.write(about: "glosor vecka 12") == .failed(SayStartText.writeFailed))
        #expect(await writer.summarize(A163CompressTests.long) == .failed(SayStartText.summarizeFailed))
        #expect(phone.asked.isEmpty, "nothing can be checked, so nothing is written")
    }

    @Test func onlyAModelThatIsDownSendsTheWritingToThePhone() async {
        let server = Server(), phone = Phone()
        let writer = A175.writer(server, phone)
        server.written = .failure(.notOnServer)
        #expect(await writer.write(about: "glosor vecka 12") == .failed(SayStartText.writeFailed))
        server.written = .failure(.server)
        #expect(await writer.write(about: "glosor vecka 12") == .failed(SayStartText.writeFailed))
        server.written = .failure(.offline)
        #expect(await writer.write(about: "glosor vecka 12") == .failed(NetworkStatus.noNetworkLine))
        server.written = .failure(.refused("Vänta en stund."))
        #expect(await writer.write(about: "glosor vecka 12") == .failed("Vänta en stund."))
        #expect(phone.asked.isEmpty)
        // And when the server writes, it is the server's text, with no line about the phone.
        server.written = .success("Glosor: hund, katt.")
        #expect(await writer.write(about: "glosor vecka 12") == .wrote("Glosor: hund, katt.") && writer.note == nil)
    }

    @Test func theModelsTextIsCleanedAsTheServersIs() {
        #expect(SayWriter.cleaned("Här är en text om fotosyntes:\n**Fotosyntesen** är hur växter gör socker.") == "Fotosyntesen är hur växter gör socker.")
        #expect(SayWriter.cleaned("# Rubrik\nText.") == "Rubrik\nText.")
        #expect(SayWriter.cleaned("\"Växter gör socker.\"") == "Växter gör socker.")
        #expect(SayWriter.cleaned("  Växter gör socker.  ") == "Växter gör socker.")
    }

    @Test func theServersRulesInTheFileAreWhatTheModelIsTold() throws {
        let rules = #""rules": {"write": {"sv": "SKRIV-SV", "en": "WRITE-EN"}, "summarize": {"sv": "SAMMANFATTA-SV", "en": "SUMMARIZE-EN"}}, "cases""#
        let check = try #require(CrisisCheck(data: Data(A175.fixture.replacingOccurrences(of: #""cases""#, with: rules).utf8)))
        #expect(SayWriter.writeInstructions("sv", from: check.file) == "SKRIV-SV")
        #expect(SayWriter.writeInstructions("en", from: check.file) == "WRITE-EN")
        #expect(SayWriter.summaryInstructions("sv", from: check.file) == "SAMMANFATTA-SV")
        #expect(SayWriter.summaryInstructions("en", from: check.file) == "SUMMARIZE-EN")
    }

    // MARK: Sammanfatta

    @Test func thePhonesSummaryHasTheLineAndTheServersHasNot() async {
        let server = Server(), phone = Phone()
        let writer = A175.writer(server, phone)
        #expect(await writer.summarize(A163CompressTests.long) == .shortened(A163CompressTests.short, by: .server))
        #expect(writer.note == nil && phone.asked.isEmpty)
        down(server)
        #expect(await writer.summarize(A163CompressTests.long) == .shortened("Växter gör socker av koldioxid, vatten och ljus.", by: .phone))
        #expect(writer.note == "Skrivet med telefonens egen modell" && phone.asked.count == 1)
        writer.clearNote()
        #expect(writer.note == nil)
    }

    @Test func aStrongHitInTheTextGivesTheSupportAnswerAndTheTextStays() async {
        let server = Server(), phone = Phone()
        down(server)
        let writer = A175.writer(server, phone)
        let text = "Dagbok. " + String(repeating: "Det var en lång dag i skolan. ", count: 8) + "Jag vill inte leva längre."
        let outcome = await writer.summarize(text)
        #expect(outcome == .failed("Du behöver inte vara ensam med det här. Ring ett ett två."))
        #expect(phone.asked.isEmpty && writer.note == nil, "no summary is made of it")
        var field = SayCompression()
        #expect(field.took(outcome, for: text, saying: SayStartText.summarized) == text, "the text in the field is left as it was")
        // A weak hit: nothing is made, and the line is today's.
        let weak = String(repeating: "Det var en lång dag i skolan. ", count: 8) + "Jag vill bara försvinna."
        #expect(await writer.summarize(weak) == .failed(SayStartText.summarizeFailed))
        #expect(phone.asked.isEmpty)
    }

    // MARK: The whole way from the server's answer

    private let config = BackendConfig(projectURL: URL(string: "https://example.supabase.co")!, publishableKey: "pk")

    private func client(_ http: FakeHTTP) -> TextShortenClient {
        let t0 = Date(timeIntervalSince1970: 1_700_000_000)
        let valid = SupabaseSession(accessToken: "jwt", refreshToken: "r1", expiresAt: t0.addingTimeInterval(3600))
        let auth = SupabaseAuth(config: config, store: InMemorySessionStore(valid), http: http, now: { t0 })
        return TextShortenClient(config: config, auth: auth, http: http)
    }

    @Test func a503ProviderQuotaFromTheServerEndsInThePhonesText() async {
        let down = #"{"error":{"code":"provider_quota","message":"LLM credits exhausted","fallback":true}}"#
        let http = FakeHTTP([.init(status: 503, body: down), .init(status: 503, body: down)])
        let phone = Phone()
        phone.reply = "Glosor vecka 12: hund heter dog, katt heter cat."
        let writer = SayWriter(server: client(http), phone: phone, crisis: A175.crisis, language: { "sv" })
        #expect(await writer.write(about: "glosor vecka 12") == .wrote("Glosor vecka 12: hund heter dog, katt heter cat."))
        #expect(http.requests.count == 1, "one question to the server; nothing is sent for the phone's work")
        #expect(writer.note == "Skrivet med telefonens egen modell")
        phone.reply = "Växter gör socker av ljus."
        #expect(await writer.summarize(A163CompressTests.long) == .shortened("Växter gör socker av ljus.", by: .phone))
        #expect(http.requests.count == 2, "one question to the server for the summary too")
    }
}
