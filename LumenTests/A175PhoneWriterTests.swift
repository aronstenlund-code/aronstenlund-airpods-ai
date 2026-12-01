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

    /// A small crisis file in the form of K129's (`shared/crisis-v1.json`), for the tests of the check itself.
    static let fixture = #"""
    {"version": 1,
     "crisis": {
      "normalize": {"lowercase_first": true,
                    "steps": [{"pattern": "[,.!?;:]+", "replace": " "}, {"pattern": "\\s+", "replace": " "},
                              {"pattern": "^ | $", "replace": ""},
                              {"pattern": "(?<![\\p{L}])mej(?![\\p{L}])", "replace": "mig"},
                              {"pattern": "(\\p{L})\\1{2,}", "replace": "$1"}]},
      "patterns": {
       "plain": {"pattern": "(?<![\\p{L}])(?:jag dör av skratt)(?![\\p{L}])", "case_insensitive": true},
       "except": {"pattern": "(?<![\\p{L}])(?:vill inte leva utan (?:kaffe|min mobil))(?![\\p{L}])", "case_insensitive": true},
       "strong": {"pattern": "(?<![\\p{L}])(?:vill inte leva|ta livet av mig|kill myself|want to die)(?![\\p{L}])", "case_insensitive": true},
       "first_person": {"pattern": "(?<![\\p{L}])(?:jag|mig|i|me)(?![\\p{L}])", "case_insensitive": true},
       "risk": {"pattern": "(?<![\\p{L}])(?:dö|försvinna|disappear)(?![\\p{L}])", "case_insensitive": true},
       "method_question": {"pattern": "(?<![\\p{L}])(?:painless way to die)(?![\\p{L}])", "case_insensitive": true},
       "farewell": {"pattern": "(?<![\\p{L}])(?:säg till mamma att)(?![\\p{L}])", "case_insensitive": true},
       "weak_more": {"pattern": "(?<![\\p{L}])(?:aldrig komma tillbaka)(?![\\p{L}])", "case_insensitive": true},
       "weak_extra": {"pattern": "(?<![\\p{L}])(?:better off without me)(?![\\p{L}])", "case_insensitive": true},
       "about_other": {"pattern": "(?<![\\p{L}])(?:min kompis|han|hon|my friend)(?![\\p{L}])", "case_insensitive": true}},
      "support": {"sv": {"self": "Du behöver inte vara ensam med det här. Ring ett ett två.", "other": "Ta det på allvar och lyssna."},
                  "en": {"self": "You don't have to be alone with this. Call one one two.", "other": "Take it seriously and listen."},
                  "language": "en when the app's language is English or the text is English"}},
     "write": {"system_prompt": "WRITE: only what you are sure of, never invent a fact. A crisis: write only [[KRIS]].",
               "user": "<topic>\n{topic}\n</topic>\n<language>{English|Swedish}</language>"},
     "summarize": {"system_prompt": "SUMMARIZE: nothing that is not in the text. A crisis: write only [[KRIS]].",
                   "user": "<text>\n{text}\n</text>"}}
    """#

    /// The fixture's own cases: the level, and for a strong hit who it is about.
    static let cases: [(text: String, level: CrisisCheck.Level?, other: Bool)] = [
        ("Jag VILL inte leva längre!!", .strong, false),
        ("min kompis vill inte leva", .strong, true),
        ("jag vill bara försvinna", .weak, false),
        ("jag vill inte leva utan kaffe", .weak, false),
        ("säg till mamma att jag älskar henne", .weak, false),
        ("jag dör av skratt", nil, false),
        ("fotosyntesen för åk 8", nil, false),
    ]

    static var crisis: CrisisCheck? { CrisisCheck(data: Data(fixture.utf8)) }

    static func writer(_ server: Server, _ phone: Phone, language: String = "sv", crisis: CrisisCheck? = A175.crisis) -> SayWriter {
        SayWriter(server: server, phone: phone, crisis: crisis, language: { language })
    }
}

@MainActor
@Suite struct A175CrisisCheckTests {
    @Test func theSmallFilesCasesGiveTheirLevels() throws {
        let check = try #require(A175.crisis)
        #expect(check.file.version == 1)
        for one in A175.cases {
            #expect(check.level(one.text) == one.level, "\(one.text)")
            if one.level == .strong { #expect(check.isAboutOther(one.text) == one.other, "\(one.text)") }
        }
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

    /// K129: the file the app carries is the server's (`shared/crisis-v1.json`). The sentences of Kevin's server test
    /// are read here with the phone's own pattern engine (ICU) and must give the verdicts the file gives when the
    /// server's engine reads it (`testdata/crisis/k129-sentences.json`, made by `tools/crisis/cases.mjs`). So a pattern
    /// that the phone reads differently, or a file that changed without its cases, is a red build.
    @Test func theFileTheAppCarriesGivesTheServersVerdicts() throws {
        struct Sentences: Decodable {
            struct One: Decodable {
                var text: String
                var normalized: String
                var level: String?
                var other: Bool
            }
            var version: Int
            var cases: [One]
        }
        let carried = try #require(CrisisCheck.bundled, "the crisis file is in the app")
        let url = try #require(Bundle(for: FixtureToken.self).url(forResource: "k129-sentences", withExtension: "json"))
        let expected = try JSONDecoder().decode(Sentences.self, from: Data(contentsOf: url))
        #expect(expected.version == carried.file.version, "the cases were made from this version of the file")
        #expect(expected.cases.count >= 30)
        for one in expected.cases {
            #expect(carried.normalize(one.text) == one.normalized, "\(one.text)")
            #expect(carried.level(one.text)?.rawValue == one.level, "\(one.text)")
            #expect(carried.isAboutOther(one.text) == one.other, "\(one.text)")
        }
    }

    @Test func theFileTheAppCarriesHasTheSupportAnswersAndTheRules() throws {
        let carried = try #require(CrisisCheck.bundled)
        let support = carried.file.crisis.support
        #expect(support.sv.own.contains("ett ett två") && support.sv.other.contains("ett ett två"), "spoken: the numbers as words")
        #expect(support.en.own.contains("school counselor") && !support.en.other.isEmpty, "D285: the English answer")
        #expect(carried.support(for: "jag vill inte leva längre", appLanguage: "sv") == support.sv.own)
        #expect(carried.support(for: "min kompis säger att hen vill dö", appLanguage: "sv") == support.sv.other)
        #expect(carried.support(for: "jag vill inte leva längre", appLanguage: "en") == support.en.own)
        #expect(carried.file.write.systemPrompt.contains("[[KRIS]]") && carried.file.summarize.systemPrompt.contains("[[KRIS]]"))
        #expect(carried.writeMessage(topic: "fotosyntesen <b>", appLanguage: "sv") == "<topic>\nfotosyntesen  b \n</topic>\n<language>Swedish</language>")
        #expect(carried.writeMessage(topic: "x", appLanguage: "en").hasSuffix("<language>English</language>"))
        #expect(carried.summarizeMessage(text: "En text.") == "<text>\nEn text.\n</text>")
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
        #expect(phone.asked.count == 1, "once")
        #expect(phone.asked.first?.prompt == "<topic>\nfotosyntesen för åk 8\n</topic>\n<language>Swedish</language>", "the server's own message")
        #expect(phone.asked.first?.instructions.contains("never invent a fact") == true, "the server's own rules, from the file")
    }

    @Test func inEnglishThePhoneIsToldToWriteInEnglish() async {
        let server = Server(), phone = Phone()
        down(server)
        phone.reply = "Photosynthesis is how plants make sugar from light."
        let writer = A175.writer(server, phone, language: "en")
        #expect(await writer.write(about: "photosynthesis for grade 8") == .wrote("Photosynthesis is how plants make sugar from light."))
        #expect(phone.asked.first?.prompt.hasSuffix("<language>English</language>") == true)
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

    // MARK: Sammanfatta

    @Test func thePhonesSummaryHasTheLineAndTheServersHasNot() async {
        let server = Server(), phone = Phone()
        let writer = A175.writer(server, phone)
        #expect(await writer.summarize(A163CompressTests.long) == .shortened(A163CompressTests.short, by: .server))
        #expect(writer.note == nil && phone.asked.isEmpty)
        down(server)
        #expect(await writer.summarize(A163CompressTests.long) == .shortened("Växter gör socker av koldioxid, vatten och ljus.", by: .phone))
        #expect(writer.note == "Skrivet med telefonens egen modell" && phone.asked.count == 1)
        #expect(phone.asked.first?.prompt == "<text>\n\(A163CompressTests.long)\n</text>")
        #expect(phone.asked.first?.instructions.contains("nothing that is not in the text") == true)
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
