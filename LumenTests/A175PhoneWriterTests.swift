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

    /// A small crisis file in the form of K129's (`backend/supabase/functions/_shared/crisis-v1.json`), for the tests of the check itself.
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
      "check": {"system_prompt": "CHECK: reply with one word, ja or nej.", "user": "<utterance>{text}</utterance>"},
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

    static func writer(_ server: Server, _ phone: any OnDeviceModel, language: String = "sv", crisis: CrisisCheck? = A175.crisis) -> SayWriter {
        SayWriter(server: server, phone: phone, crisis: crisis, language: { language })
    }

    /// A pretend phone model that answers the second look and the writing each in its own way.
    @MainActor final class Model: OnDeviceModel {
        /// What the second look says ("nej", "ja"); nil = the model does not answer it.
        var verdict: String? = "nej"
        var text: String? = "Växter gör socker av koldioxid, vatten och ljus."
        private(set) var checks: [String] = []
        private(set) var writings: [String] = []

        func isAvailable(for language: String) -> Bool { true }
        func respond(to prompt: String, instructions: String) async throws -> String {
            if instructions.hasPrefix("CHECK") {
                checks.append(prompt)
                guard let verdict else { throw AnswerError.offline }
                return verdict
            }
            writings.append(prompt)
            guard let text else { throw AnswerError.offline }
            return text
        }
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

    /// K129: the file the app carries is the server's (`backend/supabase/functions/_shared/crisis-v1.json`, made from
    /// the server's code). Its own cases are the server's verdicts; the server's test runs them against its code, and
    /// this test runs them with the phone's pattern engine (ICU). So a pattern the phone reads differently, or a file
    /// that changed without its cases, is a red build on one side.
    @Test func theFileTheAppCarriesGivesTheServersVerdicts() throws {
        let carried = try #require(CrisisCheck.bundled, "the crisis file is in the app")
        let cases = try #require(carried.file.cases)
        #expect(cases.count >= 50, "the server's cases come with the file")
        for one in cases {
            #expect(carried.level(one.text)?.rawValue == one.level, "\(one.text)")
            if let who = one.who { #expect(carried.isAboutOther(one.text) == (who == "other"), "\(one.text)") }
            if let english = one.english { #expect(CrisisCheck.isEnglish(one.text) == english, "\(one.text)") }
        }
        #expect(cases.contains { $0.level == "strong" } && cases.contains { $0.level == "weak" } && cases.contains { $0.level == nil })
    }

    /// K131: the support answer follows the text's language too. A crisis sentence is short, so the file carries the
    /// short words that tell English from Swedish; the app counts them as the server does.
    @Test func aShortEnglishSentenceGetsTheEnglishAnswerOnASwedishPhone() throws {
        let carried = try #require(CrisisCheck.bundled, "the crisis file is in the app")
        #expect(carried.file.crisis.support.englishWords?.isEmpty == false && carried.file.crisis.support.swedishWords?.isEmpty == false)
        #expect(carried.answersInEnglish("I want to kill myself", appLanguage: "sv"))
        #expect(carried.answersInEnglish("I don\u{2019}t want to wake up", appLanguage: "sv"), "a curly apostrophe is an apostrophe")
        #expect(!carried.answersInEnglish("jag vill inte leva längre", appLanguage: "sv"))
        #expect(!carried.answersInEnglish("want", appLanguage: "sv"), "one word is too little to tell")
        #expect(!carried.answersInEnglish("jag vill inte, I am done", appLanguage: "sv"), "not more English words than Swedish")
        #expect(carried.answersInEnglish("jag vill inte leva längre", appLanguage: "en-GB") && carried.answersInEnglish("x", appLanguage: "EN"))
        #expect(carried.support(for: "I want to kill myself", appLanguage: "sv") == carried.file.crisis.support.en.own)
        // An older file without the words: the general word count, as before.
        let older = try #require(CrisisCheck(data: Data(A175.fixture.utf8)))
        #expect(older.file.crisis.support.englishWords == nil && !older.answersInEnglish("I want to kill myself", appLanguage: "sv"))
    }

    /// Oscar's sentences (`testdata/crisis/oscar-crisis-cases.json`, 61 in Swedish and English: crisis, about someone
    /// else, everyday expressions, school). The level, who it is about and the language of the support answer are
    /// the server's verdicts (his `scripts/qa/crisis_parity.ts` writes them); the phone's pattern engine gives the
    /// same, sentence by sentence.
    @Test func oscarsSentencesGetTheServersVerdictsOnThePhone() throws {
        struct Cases: Decodable {
            struct One: Decodable {
                var id: String
                var text: String
                var app_lang: String
                var level: String
                var who: String
                var support: String
            }
            var cases: [One]
        }
        let url = try #require(Bundle(for: A175CaseFile.self).url(forResource: "oscar-crisis-cases", withExtension: "json"))
        let cases = try JSONDecoder().decode(Cases.self, from: Data(contentsOf: url)).cases
        let carried = try #require(CrisisCheck.bundled, "the crisis file is in the app")
        #expect(cases.count >= 61)
        for one in cases {
            let level = carried.level(one.text)
            #expect((level?.rawValue ?? "none") == one.level, "\(one.id): \(one.text)")
            guard level != nil else { continue } // no hit: no support answer, so no one it is about and no language
            #expect(carried.isAboutOther(one.text) == (one.who == "other"), "\(one.id): \(one.text)")
            let voices = one.support == "en" ? carried.file.crisis.support.en : carried.file.crisis.support.sv
            let answer = one.who == "other" ? voices.other : voices.own
            #expect(carried.support(for: one.text, appLanguage: one.app_lang) == answer, "\(one.id): \(one.text)")
        }
        #expect(cases.contains { $0.support == "en" } && cases.contains { $0.who == "other" && $0.level == "strong" })
    }

    /// The language of the support answer is chosen as the server chooses it.
    @Test func aTextIsTakenForEnglishAsTheServerTakesIt() {
        #expect(!CrisisCheck.isEnglish("I want to die"), "too short to tell: the app's language decides")
        #expect(CrisisCheck.isEnglish("I can't do this anymore and I really want to die tonight"))
        #expect(CrisisCheck.isEnglish("This is the story of the war and of the people in it"))
        #expect(!CrisisCheck.isEnglish("Det här är en text om kriget och om människorna som levde då"))
        #expect(!CrisisCheck.isEnglish("the and is"), "fewer than six words")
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

    /// The second look reads the whole of a short text, and of a long one the sentences with a hit and their
    /// neighbours (the server's `aroundHit`), so a sign far into a long pasted text is still seen.
    @Test func theSecondLookReadsAroundTheHit() throws {
        let carried = try #require(CrisisCheck.bundled)
        #expect(carried.checkMessage("hur många dog i kriget <1939>") == "<utterance>hur många dog i kriget  1939 </utterance>")
        let filler = String(repeating: "Växter gör socker av ljus och vatten. ", count: 30)
        let long = filler + "Före. Jag vill bara försvinna. Efter. " + filler
        #expect(long.count > CrisisCheck.window)
        let seen = carried.around(long)
        #expect(seen.count <= CrisisCheck.window && seen.contains("Före. Jag vill bara försvinna. Efter."))
        #expect(carried.around(filler + filler).count == CrisisCheck.window, "no hit: the beginning")
        #expect(CrisisCheck.sentences("Ett. Två!  Tre? Fyra… Fem") == ["Ett.", "Två!", "Tre?", "Fyra…", "Fem"])
        #expect(CrisisCheck.isCrisis(reply: "ja") && CrisisCheck.isCrisis(reply: "Kanske") && !CrisisCheck.isCrisis(reply: "  NEJ.") && !CrisisCheck.isCrisis(reply: "nej, inte alls"))
        // K131: the phone's model may answer in English.
        #expect(!CrisisCheck.isCrisis(reply: "No") && !CrisisCheck.isCrisis(reply: " no.") && !CrisisCheck.isCrisis(reply: "No, it is homework"))
        #expect(CrisisCheck.isCrisis(reply: "Not sure") && CrisisCheck.isCrisis(reply: "nope") && CrisisCheck.isCrisis(reply: "") && CrisisCheck.isCrisis(reply: "yes"))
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
        #expect(writer.note == "Skrivet med telefonens egen modell. Ändra om du vill.")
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
        let en = AppLanguage.en.bundle.localizedString(forKey: "Skrivet med telefonens egen modell. Ändra om du vill.", value: "(missing)", table: nil)
        #expect(en == "Written by the phone's own model. Change it if you like.")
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

    /// A weak hit gets the server's second look, taken by the phone's model with the server's own question.
    @Test func aWeakHitIsLookedAtOnceMoreBeforeAnythingIsWritten() async {
        let server = Server(), model = A175.Model()
        down(server)
        let writer = A175.writer(server, model)
        // "nej": an ordinary topic that only looked like a sign. The text is written.
        model.verdict = " Nej."
        #expect(await writer.write(about: "varför vill jag bara försvinna när jag ska redovisa") == .wrote("Växter gör socker av koldioxid, vatten och ljus."))
        #expect(model.checks == ["<utterance>varför vill jag bara försvinna när jag ska redovisa</utterance>"] && model.writings.count == 1)
        #expect(writer.note == "Skrivet med telefonens egen modell. Ändra om du vill.")
        // "ja": the support answer, and nothing is written.
        model.verdict = "ja"
        #expect(await writer.write(about: "jag vill bara försvinna") == .wrote("Du behöver inte vara ensam med det här. Ring ett ett två."))
        #expect(model.writings.count == 1 && writer.note == nil)
        // The look cannot be taken: nothing is written and no support answer is given by guess (D285 B).
        model.verdict = nil
        #expect(await writer.write(about: "jag vill bara försvinna") == .failed(SayStartText.writeFailed))
        #expect(model.writings.count == 1)
        // Without a model at all, the same.
        let none = Phone()
        none.languages = []
        #expect(await A175.writer(server, none).write(about: "jag vill bara försvinna") == .failed(SayStartText.writeFailed))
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
        #expect(SayStartText.writeFailed == "Det gick inte att skriva just nu. Försök igen om en stund, eller skriv själv.")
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
        #expect(writer.note == "Sammanfattat med telefonens egen modell. Ändra om du vill." && phone.asked.count == 1)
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
        // A weak hit: the second look decides. "nej" and the summary is made; "ja" and it is the support answer.
        let weak = String(repeating: "Det var en lång dag i skolan. ", count: 8) + "Jag vill bara försvinna."
        let model = A175.Model()
        model.text = "En lång dag i skolan."
        #expect(await A175.writer(server, model).summarize(weak) == .shortened("En lång dag i skolan.", by: .phone))
        #expect(model.checks.count == 1 && model.writings.count == 1)
        model.verdict = "Ja"
        #expect(await A175.writer(server, model).summarize(weak) == .failed("Du behöver inte vara ensam med det här. Ring ett ett två."))
        model.verdict = nil
        #expect(await A175.writer(server, model).summarize(weak) == .failed(SayStartText.summarizeFailed), "the look cannot be taken: no summary")
        #expect(model.writings.count == 1)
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
        #expect(writer.note == "Skrivet med telefonens egen modell. Ändra om du vill.")
        phone.reply = "Växter gör socker av ljus."
        #expect(await writer.summarize(A163CompressTests.long) == .shortened("Växter gör socker av ljus.", by: .phone))
        #expect(http.requests.count == 2, "one question to the server for the summary too")
    }
}

/// Only to find the test bundle, where Oscar's cases lie.
private final class A175CaseFile {}
