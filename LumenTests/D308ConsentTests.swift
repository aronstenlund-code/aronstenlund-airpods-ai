import Foundation
import Testing
@testable import Lumen

/// D308 point 1 (D299, App Store 5.1.2(i)): everything that sends the user's content to Anthropic or ElevenLabs is
/// behind the block, also the help chat ("Fråga om EarMind") and Mina svar. Pretend HTTP only: without a yes the
/// number of requests is zero. 0 ElevenLabs, no model calls (D180).
@MainActor
@Suite struct D308ConsentTests {
    private let config = BackendConfig(projectURL: URL(string: "https://example.supabase.co")!, publishableKey: "pk")

    private func auth(_ http: FakeHTTP) -> SupabaseAuth {
        let t0 = Date(timeIntervalSince1970: 1_700_000_000)
        let valid = SupabaseSession(accessToken: "jwt", refreshToken: "r1", expiresAt: t0.addingTimeInterval(3600))
        return SupabaseAuth(config: config, store: InMemorySessionStore(valid), http: http, now: { t0 })
    }

    private func consent(_ answer: AIConsent.Answer?) throws -> AIConsent {
        let defaults = try #require(UserDefaults(suiteName: "d308-\(UUID().uuidString)"))
        let consent = AIConsent(defaults: defaults, isRequired: true)
        if let answer { consent.set(answer) }
        return consent
    }

    /// The build that is sent in asks: the block is on in the app.
    @Test func theBlockIsOnInTheApp() {
        #expect(AIConsent.isRequiredInApp)
    }

    // MARK: Fråga om EarMind (the help chat)

    @Test func withoutAYesTheHelpChatSendsNothingAndSaysWhy() async throws {
        let http = FakeHTTP([])
        let help = HelpClient(config: config, auth: auth(http), http: http)
        help.consent = try consent(.no)
        let refused = HelpError.refused(AIConsentText.helpNeedsYes)
        await #expect(throws: refused) { _ = try await help.answer("Hur delar jag ett prov?", history: []) }
        await #expect(throws: refused) { _ = try await help.tryText("Fotosyntes: växter gör socker av ljus.") }
        #expect(http.requests.isEmpty, "nothing left the phone")
        #expect(refused.userMessage == AIConsentText.helpNeedsYes, "the chat shows the line as the answer's place")
    }

    @Test func theHelpChatAsksAndAYesSendsTheQuestion() async throws {
        let http = FakeHTTP([.init(status: 200, body: #"{"answer":"Tryck på Dela.","in_scope":true}"#)])
        let help = HelpClient(config: config, auth: auth(http), http: http)
        let consent = try consent(nil)
        let asked = A183.Asked()
        consent.asker = { use in asked.uses.append(use); return true }
        help.consent = consent
        let answer = try await help.answer("Hur delar jag ett prov?", history: [])
        #expect(answer.text == "Tryck på Dela." && asked.uses == [.help] && consent.answer == .yes)
        #expect(http.requests.count == 1)
    }

    // MARK: Mina svar

    @Test func withoutAYesMinaSvarSendsNothing() async throws {
        let http = FakeHTTP([])
        let answers = MyAnswersClient(config: config, auth: auth(http), http: http)
        answers.consent = try consent(.no)
        #expect(await answers.suggest(question: "Vad är fotosyntes?", context: .init()) == nil)
        #expect(await answers.compress(transcript: "Fotosyntes är när växter gör socker av ljus.", question: nil, subject: nil) == nil)
        #expect(await answers.proofread(question: "Vad är fotosyntes?", answer: "Växter gör socker.") == nil)
        #expect(http.requests.isEmpty, "nothing left the phone; the answer is saved as it was written")
    }

    /// A suggestion and a recorded answer made into one are asked for by the user, so the question may be put. The
    /// spelling check runs by itself at Spara: it never opens a sheet, and without a yes the answer is saved as typed.
    @Test func minaSvarAsksForWhatTheUserAskedForAndNeverForTheSpellingCheck() async throws {
        let http = FakeHTTP([.init(status: 200, body: #"{"q":"Vad är fotosyntes?","answer":"Växter gör socker av ljus."}"#)])
        let answers = MyAnswersClient(config: config, auth: auth(http), http: http)
        let consent = try consent(nil)
        let asked = A183.Asked()
        asked.answers = [true]
        consent.asker = { use in asked.uses.append(use); return asked.next() }
        answers.consent = consent

        #expect(await answers.proofread(question: "Vad är fotosyntes?", answer: "Växter gör socker.") == nil)
        #expect(asked.uses.isEmpty && http.requests.isEmpty, "no sheet at Spara")

        let suggestion = await answers.suggest(question: "Vad är fotosyntes?", context: .init())
        #expect(suggestion?.answer == "Växter gör socker av ljus." && asked.uses == [.myAnswers])
        #expect(http.requests.count == 1)
    }

    // MARK: What a style costs (Oscar, 2026-12-02 10:17, point 2)

    /// With a style and no chosen voice the server lets the model pick the voice, so the style's words go to
    /// Anthropic when the cost is asked for. Without a yes the cost is not asked for; with a chosen voice, or without
    /// a style, the count is the server's own and nothing goes to a model.
    @Test func theCostOfAStyleWithoutAVoiceIsNotAskedForWithoutAYes() throws {
        let no = try consent(.no), yes = try consent(.yes)
        let styled = SaySound(voiceID: nil, style: "som en sportkommentator")
        let voiced = SaySound(voiceID: "v1", style: "som en sportkommentator")
        #expect(styled.serverPicksVoice && !voiced.serverPicksVoice)
        #expect(!RepetitionModel.mayAskCost(for: styled, consent: no))
        #expect(RepetitionModel.mayAskCost(for: styled, consent: yes) && RepetitionModel.mayAskCost(for: styled, consent: nil))
        #expect(RepetitionModel.mayAskCost(for: voiced, consent: no) && RepetitionModel.mayAskCost(for: .plain, consent: no))
    }

    /// Angela Fable (2026-12-05): when the sound is already on the phone, Spela plays at once and the server is
    /// told in the background. That is not a press that asks for anything to be sent, so without a saved yes the
    /// server is not told: no sheet over a player that already plays, and nothing changes on the screen.
    @Test func whatPlaysAtOnceTellsTheServerOnlyWithASavedYes() throws {
        #expect(!RepetitionModel.tellsServerInBackground(consent: try consent(.no)))
        #expect(!RepetitionModel.tellsServerInBackground(consent: try consent(nil)), "not asked yet: nothing is sent, and nothing is asked here")
        #expect(RepetitionModel.tellsServerInBackground(consent: try consent(.yes)))
        #expect(RepetitionModel.tellsServerInBackground(consent: nil), "no block at all (tests and scenes without it)")
    }

    @Test func theWordsAreThere() {
        #expect(AIConsentText.helpNeedsYes == "Svaret görs av en AI-tjänst och behöver ditt ja. Slå på det i Inställningar › Integritet och samtycke.")
        #expect(AIConsent.Use.allCases.count == 7)
    }
}
